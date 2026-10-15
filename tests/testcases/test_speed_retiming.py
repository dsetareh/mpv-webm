from tests.mpv_ipc import MpvScriptMessageEvent
from .base_test_case import BaseTestCase
from pathlib import Path

import subprocess
import tempfile
import time


class TestSpeedRetiming(BaseTestCase):
    # Regression tests for the upstream non-1x speed fix (ekisu/mpv-webm#233):
    # --start/--end must stay in the source domain while the retimed filter
    # chain shifts the encoder timeline, otherwise the wrong segment is
    # encoded. Either speed source (the video_speed option or the player's
    # playback speed) must halve the output duration of a 2x-speed encode.

    def setUp(self) -> None:
        super().setUp()
        self.outdir = tempfile.mkdtemp(prefix='webm-speed-test-')

    def _encode_two_to_six_at(self, speed_option, playback_speed):
        self.openTestVideoFile(Path('tests/videos/big_buck_bunny_10s.mp4'))

        self.updateScriptOptions({
            'output_format': 'mp4',
            'twopass': False,
            'video_speed': speed_option,
            'output_directory': self.outdir,
        })
        if playback_speed != 1:
            self.sendCommandToMpv({'command': ['set_property', 'speed', playback_speed]})

        self.sendKeyPress('Shift+W')
        self.waitForEvent('webm-show-main-page')
        time.sleep(1)

        # Select source 2s..6s (4s) -> ~2s of output at 2x.
        self.sendCommandToMpv({'command': ['seek', 2, 'absolute']})
        time.sleep(0.5)
        self.sendKeyPress('1')
        self.sendCommandToMpv({'command': ['seek', 6, 'absolute']})
        time.sleep(0.5)
        self.sendKeyPress('2')
        time.sleep(0.5)
        self.sendKeyPress('e')

        finished_event = self.waitForEvent('webm-encode-finished', timeout=240)
        self.assertIsInstance(finished_event, MpvScriptMessageEvent)
        self.assertEqual(['webm-encode-finished', 'success'], finished_event.args)

        outputs = list(Path(self.outdir).glob('*.mp4'))
        self.assertEqual(len(outputs), 1, f'expected one output, got {outputs}')
        duration = float(subprocess.check_output([
            'ffprobe', '-v', 'error', '-show_entries', 'format=duration',
            '-of', 'csv=p=0', str(outputs[0]),
        ]).strip())
        # Strict segment check: a wrong-domain --start/--end encodes the wrong
        # part of the file and produces a duration far from 2s.
        self.assertGreater(duration, 1.2, f'output duration {duration}s too short')
        self.assertLess(duration, 2.8, f'output duration {duration}s too long')

    def test_video_speed_option_two(self):
        self._encode_two_to_six_at(2, 1)

    def test_playback_speed_two(self):
        self._encode_two_to_six_at(1, 2)

    def test_video_speed_applies_to_non_mp4_formats(self):
        # The old per-codec speed flags only handled libx264; vp8/vp9/av1/hevc
        # silently ignored video_speed. Pin that every video format retimes.
        self.openTestVideoFile(Path('tests/videos/big_buck_bunny_10s.mp4'))
        self.updateScriptOptions({
            'output_format': 'webm-vp9',
            'twopass': False,
            'video_speed': 2,
            'output_directory': self.outdir,
        })
        self.sendKeyPress('Shift+W')
        self.waitForEvent('webm-show-main-page')
        time.sleep(1)
        self.sendKeyPress('e')

        finished_event = self.waitForEvent('webm-encode-finished', timeout=240)
        self.assertIsInstance(finished_event, MpvScriptMessageEvent)
        self.assertEqual(['webm-encode-finished', 'success'], finished_event.args)

        outputs = list(Path(self.outdir).glob('*.webm'))
        self.assertEqual(len(outputs), 1, f'expected one output, got {outputs}')
        duration = float(subprocess.check_output([
            'ffprobe', '-v', 'error', '-show_entries', 'format=duration',
            '-of', 'csv=p=0', str(outputs[0]),
        ]).strip())
        # Full 10s source at 2x -> ~5s output.
        self.assertGreater(duration, 3.5, f'output duration {duration}s too short')
        self.assertLess(duration, 6.5, f'output duration {duration}s too long')
