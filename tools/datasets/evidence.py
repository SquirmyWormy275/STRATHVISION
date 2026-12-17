"""Bind genuine feedback and human identity review to a validated research split."""
import argparse
from collections import Counter
from datetime import datetime
import hashlib
import json
import math
from pathlib import Path
import sys

try:
    from . import splits
    from .inventory import sha256, write_json
except ImportError:
    import splits
    from inventory import sha256, write_json

require = splits.require


def nonempty(value):
    return isinstance(value, str) and bool(value.strip())


def timestamp(value):
    if not nonempty(value):
        return False
    try:
        return datetime.fromisoformat(value.replace('Z', '+00:00')).utcoffset() is not None
    except ValueError:
        return False


def load_inputs(inventory_path, provenance_path, plan_path, feedback_path, prior_paths=()):
    # Read once: validated structures and their hashes always refer to the same bytes.
    paths = [inventory_path, provenance_path, plan_path, feedback_path, *prior_paths]
    raw = [Path(path).read_bytes() for path in paths]
    docs = [splits.parse_json(value) for value in raw]
    hashes = [hashlib.sha256(value).hexdigest() for value in raw]
    inventory, provenance, plan, feedback = docs[:4]
    expected = splits.build(inventory, provenance, docs[4:])
    expected['inputs'] = {'inventory_sha256': hashes[0], 'provenance_sha256': hashes[1],
                          'prior_plan_sha256': hashes[4:]}
    expected['tool_sha256'] = sha256(Path(splits.__file__))
    require(plan == expected, 'Split does not match its exact inputs and current safeguards')
    require(feedback.get('format') == 'coach-feedback/1', 'Expected coach-feedback/1')
    splits.content_id(feedback.get('packet_reference_sha256'))
    entries = feedback.get('entries')
    require(isinstance(entries, list), 'Feedback entries must be a list')
    ids = set()
    source_ids = set(plan['exposure'])
    for entry in entries:
        require(isinstance(entry, dict), 'Feedback entry must be an object')
        key = entry.get('feedback_id')
        require(nonempty(key) and key not in ids, 'Feedback IDs must be unique and nonempty')
        ids.add(key)
        require(entry.get('clip_sha256') in source_ids, 'Feedback source missing from inventory')
    return docs[:4], {'inventory_sha256': hashes[0], 'provenance_sha256': hashes[1],
                      'plan_sha256': hashes[2], 'feedback_sha256': hashes[3],
                      'prior_plan_sha256': hashes[4:]}


def declared_scope(inventory, selected=()):
    available = {source['sha256'] for source in inventory['sources']}
    require(len(selected) == len(set(selected)), 'Duplicate source scope selection')
    chosen = set(selected) if selected else available
    require(chosen and chosen <= available, 'Scope must contain known inventory sources')
    return chosen


def template(documents, inputs, selected=()):
    inventory, _, _, feedback = documents
    chosen = declared_scope(inventory, selected)
    require(all(entry['clip_sha256'] in chosen for entry in feedback['entries']),
            'All supplied feedback must belong to the declared scope')
    return {'format': 'research-evidence-review/1', 'inputs': inputs,
            'evidence_kind': 'unconfirmed',
            'sources': {source: {'reviewed': False, 'athlete_ids': [], 'event_ids': [],
                                 'reviewer_id': '', 'reviewed_at': '', 'evidence': ''}
                        for source in sorted(chosen)},
            'reviewers': {reviewer: {'independent_of_model_development': False,
                                    'qualification_reviewed': False, 'reviewed_by': '',
                                    'reviewed_at': '', 'evidence': ''}
                          for reviewer in sorted({entry.get('author_id', '')
                                                  for entry in feedback['entries']}) if reviewer},
            'labels': {entry['feedback_id']: {'reviewed': False, 'uncertainty': 'unreviewed',
                                             'reviewer_id': '', 'reviewed_at': '', 'evidence': ''}
                       for entry in feedback['entries']}}


def audit(documents, inputs, review, selected=()):
    inventory, provenance, plan, feedback = documents
    require(review.get('format') == 'research-evidence-review/1', 'Expected research-evidence-review/1')
    require(review.get('inputs') == inputs, 'Review is stale: exact evidence inputs changed')
    sources = review.get('sources')
    chosen = declared_scope(inventory, selected)
    require(isinstance(sources, dict) and set(sources) == chosen,
            'Review sources must exactly match the declared scope; use --source explicitly for a subset')
    reviewers, labels = review.get('reviewers'), review.get('labels')
    require(isinstance(reviewers, dict) and isinstance(labels, dict), 'Missing reviewers or labels')
    require(set(labels) == {entry['feedback_id'] for entry in feedback['entries']},
            'Label reviews must cover the exact feedback IDs')
    require(all(entry['clip_sha256'] in sources for entry in feedback['entries']),
            'Feedback source outside declared review scope')
    blockers = Counter()
    if review.get('evidence_kind') != 'real':
        blockers['real_evidence_not_attested'] += 1
    assignments = {source: group['split'] for group in plan['groups'] for source in group['sources']}
    durations = {source['sha256']: source['media'].get('duration_s') for source in inventory['sources']}
    identity_ok = set()
    for source, row in sources.items():
        require(isinstance(row, dict), 'Source identity review must be an object')
        athletes = splits.strings(row.get('athlete_ids', []), 'athlete_ids')
        events = splits.strings(row.get('event_ids', []), 'event_ids')
        complete = (row.get('reviewed') is True and athletes and events
                    and nonempty(row.get('reviewer_id')) and timestamp(row.get('reviewed_at'))
                    and nonempty(row.get('evidence')))
        if complete:
            identity_ok.add(source)
        else:
            blockers['unresolved_athlete_or_event_identity'] += 1
        if assignments[source] == 'quarantine':
            blockers['quarantined_source_session'] += 1
    seen_strokes, usable, uncertain, labelled_sources = set(), 0, 0, set()
    for entry in feedback['entries']:
        source = entry['clip_sha256']
        row = labels[entry['feedback_id']]
        require(isinstance(row, dict), 'Label review must be an object')
        span = entry.get('stroke_span_s')
        duration = durations[source]
        require(isinstance(span, list) and len(span) == 2
                and all(type(x) in (int, float) and math.isfinite(x) for x in span)
                and type(duration) in (int, float) and math.isfinite(duration)
                and 0 <= span[0] < span[1] <= duration, 'Invalid source-relative stroke span')
        key = (source, entry.get('event_id'), tuple(span), entry.get('attribute'))
        require(key not in seen_strokes, 'Duplicate source/event/stroke/attribute judgment')
        seen_strokes.add(key)
        expected_partition = 'fit' if assignments[source] == 'train' else 'evaluation'
        issues = []
        if assignments[source] == 'test':
            issues.append('test_labels_need_separate_frozen_opening_protocol')
        if entry.get('partition') != expected_partition:
            issues.append('feedback_partition_mismatch')
        if entry.get('event_id') not in sources[source].get('event_ids', []):
            issues.append('feedback_event_not_identity_confirmed')
        if not (entry.get('reviewed') is True and entry.get('single_stroke_confirmed') is True
                and entry.get('author_role') == 'coach' and nonempty(entry.get('author_id'))
                and nonempty(entry.get('reviewer_id')) and timestamp(entry.get('created_at'))
                and nonempty(entry.get('provenance')) and entry.get('label') in ('red', 'green')
                and entry.get('attribute') in ('Slope', 'Spacing', 'Hinge', 'Path')):
            issues.append('incomplete_human_judgment')
        reviewer = reviewers.get(entry.get('author_id'), {})
        require(isinstance(reviewer, dict), 'Reviewer attestation must be an object')
        if not (reviewer.get('independent_of_model_development') is True
                and reviewer.get('qualification_reviewed') is True
                and nonempty(reviewer.get('reviewed_by')) and timestamp(reviewer.get('reviewed_at'))
                and nonempty(reviewer.get('evidence'))):
            issues.append('missing_independent_coach_attestation')
        if not (row.get('reviewed') is True and nonempty(row.get('reviewer_id'))
                and timestamp(row.get('reviewed_at')) and nonempty(row.get('evidence'))
                and row.get('uncertainty') in ('clear', 'uncertain')):
            issues.append('missing_label_uncertainty_review')
        elif row['uncertainty'] == 'uncertain':
            uncertain += 1
        if source not in identity_ok or assignments[source] == 'quarantine':
            issues.append('label_source_not_eligible')
        blockers.update(issues)
        if not issues and row['uncertainty'] == 'clear' and review.get('evidence_kind') == 'real':
            usable += 1
            labelled_sources.add(source)
    if not usable:
        blockers['no_usable_independent_labels'] += 1
    unlabelled = set(sources) - labelled_sources
    if unlabelled:
        blockers['sources_without_usable_independent_labels'] += len(unlabelled)
    sessions = {session for source in labelled_sources
                for session in provenance['sources'][source]['session_ids']}
    return {'format': 'research-evidence-report/1',
            'status': 'blocked' if blockers else 'reviewable',
            'inputs': inputs, 'scope_sources': len(sources),
            'scope_sha256': hashlib.sha256('\n'.join(sorted(chosen)).encode()).hexdigest(),
            'counts': {'identity_reviewed_sources': len(identity_ok),
                       'source_splits': dict(sorted(Counter(assignments[s] for s in sources).items())),
                       'feedback_entries': len(feedback['entries']), 'usable_independent_labels': usable,
                       'uncertain_labels': uncertain, 'labelled_sources': len(labelled_sources),
                       'labelled_sessions': len(sessions)},
            'blockers': dict(sorted(blockers.items())), 'promotion_authorized': False,
            'limitations': ['Human identity, credentials and independence are attestations, not verified facts.',
                            'Reviewable means intake structure is complete; no sample-size or accuracy gate passes.',
                            'Archived inventory binding does not rehash media or assert current source availability.',
                            'Frozen protocol, independent contact/implement measurements and holdout opening remain separate gates.',
                            'No training, bounded update, product promotion or learning benefit is authorized.']}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['prepare', 'audit'])
    for field in ('inventory', 'provenance', 'plan', 'feedback', 'output'):
        parser.add_argument('--' + field, required=True, type=Path)
    parser.add_argument('--prior-plan', action='append', default=[], type=Path)
    parser.add_argument('--source', action='append', default=[],
                        help='Explicit source SHA-256 scope; repeat for prepare and audit (default: full inventory)')
    parser.add_argument('--review', type=Path)
    args = parser.parse_args()
    try:
        documents, inputs = load_inputs(args.inventory, args.provenance, args.plan,
                                       args.feedback, args.prior_plan)
        if args.action == 'prepare':
            result = template(documents, inputs, args.source)
            filename, code = 'review-template.json', 0
        else:
            require(args.review is not None, 'audit requires --review')
            raw = args.review.read_bytes()
            result = audit(documents, inputs, splits.parse_json(raw), args.source)
            result['review_sha256'] = hashlib.sha256(raw).hexdigest()
            result['tool_sha256'] = sha256(Path(__file__))
            filename, code = 'report.json', 0 if result['status'] == 'reviewable' else 3
        # Metadata-only auditing also works while the original media drive is offline.
        root = Path(documents[0]['root'])
        require(root.is_absolute(), 'Inventory source root must be absolute')
        root, output = root.resolve(), args.output.resolve()
        require(output != root and root not in output.parents, 'Output must be outside the source tree')
        output.mkdir(parents=True, exist_ok=False, mode=0o700)
        write_json(output / filename, result)
        print(json.dumps({'artifact': str(output / filename), 'status': result.get('status', 'unreviewed'),
                          'blockers': result.get('blockers', {})}, sort_keys=True))
        return code
    except (OSError, ValueError, KeyError, TypeError, AttributeError) as exc:
        print(f'Evidence intake refused: {exc}', file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())
