import json
import unittest
from unittest.mock import patch

from tools.datasets import archive_gurr_release


class RemoteAssetTests(unittest.TestCase):
    def test_lists_assets_from_every_page(self):
        first_page = [{"name": f"clip-{index:03}.mp4"} for index in range(100)]
        later_asset = {"name": "clip-100.mp4", "state": "uploaded"}
        pages = [first_page, [later_asset]]

        with patch.object(archive_gurr_release, "command", return_value=json.dumps(pages)) as command:
            assets = archive_gurr_release.remote_assets(42)

        command.assert_called_once_with(
            "gh",
            "api",
            "--paginate",
            "--slurp",
            f"repos/{archive_gurr_release.REPO}/releases/42/assets?per_page=100",
        )
        self.assertEqual(len(assets), 101)
        self.assertEqual(assets["clip-000.mp4"], first_page[0])
        self.assertEqual(assets[later_asset["name"]], later_asset)
