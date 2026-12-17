"""All identities and judgments in these software tests are synthetic fixtures."""
import copy
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from tools.datasets import evidence, splits
from tools.datasets.test_splits import fixture


class EvidenceTests(unittest.TestCase):
    def setUp(self):
        inventory, provenance, ids = fixture(2)
        inventory['root'] = '/synthetic/offline/media'
        self.ids = ids
        self.documents = [inventory, provenance, splits.build(inventory, provenance),
                          {'format': 'coach-feedback/1', 'packet_reference_sha256': 'f' * 64,
                           'entries': [self.entry(source, index) for index, source in enumerate(ids)]}]
        self.inputs = {'fixture': 'synthetic only'}
        self.review = evidence.template(self.documents, self.inputs)
        self.review['evidence_kind'] = 'real'  # Exercise the attestation path, not real evidence.
        for row in self.review['sources'].values():
            row.update(reviewed=True, athlete_ids=['synthetic-athlete'], event_ids=['standing_block'],
                       reviewer_id='fixture-curator', reviewed_at='2026-12-17T01:00:00Z',
                       evidence='Synthetic identity receipt for software tests only')
        for row in self.review['reviewers'].values():
            row.update(independent_of_model_development=True, qualification_reviewed=True,
                       reviewed_by='fixture-curator', reviewed_at='2026-12-17T01:00:00Z',
                       evidence='Synthetic independence receipt for software tests only')
        for row in self.review['labels'].values():
            row.update(reviewed=True, uncertainty='clear', reviewer_id='fixture-curator',
                       reviewed_at='2026-12-17T01:00:00Z', evidence='Synthetic uncertainty receipt')

    def entry(self, source, index):
        return {'feedback_id': f'fixture-{index}', 'clip_sha256': source,
                'event_id': 'standing_block', 'partition': 'fit' if index == 0 else 'evaluation',
                'stroke_span_s': [0.1, 0.9], 'attribute': 'Slope', 'label': 'green',
                'author_id': 'fixture-coach', 'author_role': 'coach', 'reviewer_id': 'fixture-coach',
                'reviewed': True, 'single_stroke_confirmed': True,
                'created_at': '2026-12-17T01:00:00Z', 'provenance': 'Synthetic test judgment'}

    def run_audit(self):
        return evidence.audit(self.documents, self.inputs, self.review)

    def test_reviewable_is_never_promotion_or_accuracy_acceptance(self):
        report = self.run_audit()
        self.assertEqual(report['status'], 'reviewable')
        self.assertEqual(report['counts']['usable_independent_labels'], 2)
        self.assertEqual(report['counts']['labelled_sessions'], 2)
        self.assertIs(report['promotion_authorized'], False)
        rendered = json.dumps(report)
        for private in ['synthetic-athlete', 'fixture-coach', self.ids[0], '/synthetic/offline']:
            self.assertNotIn(private, rendered)

    def test_template_never_supplies_judgments_identity_or_attestations(self):
        self.review = evidence.template(self.documents, self.inputs)
        self.assertEqual(self.review['evidence_kind'], 'unconfirmed')
        self.assertTrue(all(not row['reviewed'] for row in self.review['sources'].values()))
        report = self.run_audit()
        self.assertEqual(report['status'], 'blocked')
        self.assertEqual(report['counts']['usable_independent_labels'], 0)

    def test_synthetic_attestation_never_counts_as_independent_labels(self):
        self.review['evidence_kind'] = 'synthetic'
        report = self.run_audit()
        self.assertEqual(report['status'], 'blocked')
        self.assertEqual(report['counts']['usable_independent_labels'], 0)

    def test_missing_labels_do_not_pass_with_complete_identities(self):
        self.documents[3]['entries'] = []
        self.review['labels'] = {}
        self.assertIn('no_usable_independent_labels', self.run_audit()['blockers'])

    def test_uncertain_label_retained_but_not_usable(self):
        self.review['labels']['fixture-0']['uncertainty'] = 'uncertain'
        report = self.run_audit()
        self.assertEqual(report['counts']['uncertain_labels'], 1)
        self.assertEqual(report['counts']['usable_independent_labels'], 1)
        self.assertEqual(report['status'], 'blocked')

    def test_unreviewed_credentials_or_developer_authorship_block(self):
        for field in ['qualification_reviewed', 'independent_of_model_development']:
            with self.subTest(field=field):
                old = copy.deepcopy(self.review)
                self.review['reviewers']['fixture-coach'][field] = False
                self.assertEqual(self.run_audit()['blockers']['missing_independent_coach_attestation'], 2)
                self.review = old

    def test_test_labels_cannot_open_holdout_through_intake(self):
        self.documents[2]['groups'][0]['split'] = 'test'
        source = self.documents[2]['groups'][0]['sources'][0]
        for row in self.documents[3]['entries']:
            if row['clip_sha256'] == source:
                row['partition'] = 'evaluation'
        self.assertIn('test_labels_need_separate_frozen_opening_protocol', self.run_audit()['blockers'])

    def test_quarantine_and_event_mismatch_block(self):
        self.documents[2]['groups'][0]['split'] = 'quarantine'
        self.documents[3]['entries'][0]['event_id'] = 'underhand'
        report = self.run_audit()
        self.assertIn('quarantined_source_session', report['blockers'])
        self.assertIn('feedback_event_not_identity_confirmed', report['blockers'])

    def test_copied_or_conflicting_judgment_cannot_inflate_counts(self):
        duplicate = copy.deepcopy(self.documents[3]['entries'][0])
        duplicate['feedback_id'] = 'copy'
        duplicate['label'] = 'red'
        self.documents[3]['entries'].append(duplicate)
        self.review['labels']['copy'] = copy.deepcopy(self.review['labels']['fixture-0'])
        with self.assertRaisesRegex(ValueError, 'Duplicate source/event/stroke'):
            self.run_audit()

    def test_bad_timestamp_and_partition_fail_closed(self):
        self.documents[3]['entries'][0]['created_at'] = '2026-12-17'  # No timezone.
        self.documents[3]['entries'][0]['partition'] = 'evaluation'
        report = self.run_audit()
        self.assertIn('incomplete_human_judgment', report['blockers'])
        self.assertIn('feedback_partition_mismatch', report['blockers'])

    def test_invalid_bool_nonfinite_and_outside_source_spans_refused(self):
        for span in [[False, 0.9], [0, float('nan')], [-1, .5], [0, 1.1]]:
            with self.subTest(span=span), self.assertRaisesRegex(ValueError, 'stroke span'):
                self.documents[3]['entries'][0]['stroke_span_s'] = span
                self.run_audit()

    def test_stale_or_scope_changed_review_refused(self):
        self.review['inputs'] = {'changed': True}
        with self.assertRaisesRegex(ValueError, 'stale'):
            self.run_audit()
        self.review['inputs'] = self.inputs
        del self.review['sources'][self.ids[0]]
        with self.assertRaisesRegex(ValueError, 'outside declared'):
            self.run_audit()

    def test_cli_binds_inputs_refuses_overwrite_and_audits_offline(self):
        with tempfile.TemporaryDirectory() as folder:
            directory = Path(folder)
            inventory, provenance, _, feedback = self.documents
            paths = [directory / name for name in ['inventory.json', 'provenance.json', 'plan.json', 'feedback.json']]
            for path, data in zip(paths, [inventory, provenance, {}, feedback]):
                path.write_text(json.dumps(data))
            plan, _ = splits.bound_plan(paths[0], paths[1], [])
            paths[2].write_text(json.dumps(plan))
            command = [sys.executable, 'tools/datasets/evidence.py']
            arguments = [part for field, path in zip(['inventory', 'provenance', 'plan', 'feedback'], paths)
                         for part in ['--' + field, str(path)]]
            def run(action, output, extra=()):
                return subprocess.run(command + [action] + arguments + ['--output', str(directory / output)]
                                      + list(extra), capture_output=True, text=True)
            before = [path.read_bytes() for path in paths]
            prepared = run('prepare', 'intake')
            self.assertEqual(prepared.returncode, 0, prepared.stderr)
            self.assertEqual(run('prepare', 'intake').returncode, 2)
            args = ['--review', str(directory / 'intake/review-template.json')]
            blocked = run('audit', 'audit', args)
            self.assertEqual(blocked.returncode, 3, blocked.stderr)
            report = json.loads((directory / 'audit/report.json').read_text())
            self.assertEqual(report['status'], 'blocked')
            self.assertEqual(before, [path.read_bytes() for path in paths])
            paths[3].write_bytes(paths[3].read_bytes() + b'\n')
            self.assertEqual(run('audit', 'stale', args).returncode, 2)
            paths[2].write_text(json.dumps({**plan, 'summary': {'test': 999}}))
            self.assertEqual(run('prepare', 'tampered').returncode, 2)

    def test_prior_plan_omission_and_duplicate_json_keys_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            directory = Path(folder)
            paths = [directory / name for name in ['inventory', 'provenance', 'plan', 'feedback', 'prior']]
            for path, data in zip(paths, self.documents + [self.documents[2]]):
                path.write_text(json.dumps(data))
            plan, _ = splits.bound_plan(paths[0], paths[1], [paths[4]])
            paths[2].write_text(json.dumps(plan))
            evidence.load_inputs(*paths[:4], [paths[4]])
            with self.assertRaisesRegex(ValueError, 'exact inputs'):
                evidence.load_inputs(*paths[:4])
            paths[3].write_text('{"format": "coach-feedback/1", "format": "other"}')
            with self.assertRaisesRegex(ValueError, 'Duplicate JSON key'):
                evidence.load_inputs(*paths[:4], [paths[4]])


if __name__ == '__main__':
    unittest.main()
