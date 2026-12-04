"""R5: elapsed totals cannot grow without their corresponding completed calls."""
import importlib.util
from pathlib import Path
import unittest


SPEC = importlib.util.spec_from_file_location('count_elapsed_fixture',
    Path(__file__).with_name('test_wallet_replay_corrections.py'))
f = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(f)
o = f.o


def fixture(points, batches=None):
    """Prepare new rows without changing the earlier fixture or its assertions."""
    rows = f.fixture(points=points, batches=batches)
    for stream, kind, maximum in (('pipeline', 'apply', 150),
                                 ('apply', 'helper', 100), ('replay', 'replay', 100)):
        for row in rows[stream][1:-1]:
            for lane in row['lanes']:
                lane[kind + 'MaxMs'] = min(maximum, lane[kind + 'TotalMs'])
    return rows


class CountElapsedGuards(unittest.TestCase):
    def check(self, rows, verdict, ratio=None):
        for stream, data in rows.items():
            self.assertEqual(o.parse_rows(f.encoded(data), stream), (data, False))
        # Keep the counterexamples independent of maximum/total constraints.
        for stream, kind in (('pipeline', 'apply'), ('apply', 'helper'), ('replay', 'replay')):
            previous = [0, 0]
            for row in o.periodic(rows[stream], stream):
                for index, lane in enumerate(row['lanes']):
                    maximum = lane[kind + 'MaxMs']
                    total = lane[kind + 'TotalMs']
                    self.assertLessEqual(previous[index], maximum)
                    self.assertLessEqual(maximum, total)
                    self.assertLessEqual(total, lane[kind + 'Calls'] * maximum)
                    previous[index] = maximum
        for lane in o.hypothesis(rows, False)['lanes']:
            self.assertEqual(lane['verdict'], verdict)
            self.assertEqual(lane['ratio'], ratio)

    def test_exact_parsed_phantom_elapsed_cannot_flip_verdict_to_supported(self):
        self.check(fixture(((2, 150, 100, 85), (2, 300, 200, 185),
                            (3, 450, 300, 255))), 'inconclusive')

    def test_exact_valid_paused_control_remains_falsified(self):
        self.check(fixture(((2, 150, 100, 85), (2, 150, 100, 85),
                            (3, 300, 200, 155))), 'falsified', 0.70)

    def test_outer_only_elapsed_without_calls_is_inconclusive(self):
        self.check(fixture(((2, 150, 100, 85), (2, 300, 100, 85),
                            (3, 450, 200, 170))), 'inconclusive')

    def test_inner_elapsed_without_calls_despite_valid_outer_work_is_inconclusive(self):
        for middle_replay, final_replay in ((85, 170), (185, 255)):
            with self.subTest(middle_replay=middle_replay):
                self.check(fixture(((2, 150, 100, 85), (2, 300, 200, middle_replay),
                                    (3, 450, 300, final_replay)),
                                   batches=((0, 0), (1, 1), (1, 1))), 'inconclusive')

    def test_empty_and_progress_work_may_advance_only_outer_timer(self):
        for batches in (((0, 0), (1, 0), (1, 0)),
                        ((0, 0), (0, 1), (0, 1)),
                        ((0, 0), (1, 1), (1, 1))):
            with self.subTest(batches=batches):
                self.check(fixture(((1, 150, 100, 85), (1, 300, 100, 85),
                                    (2, 450, 200, 170)), batches=batches), 'supported', 0.85)

    def test_positive_calls_with_zero_elapsed_remain_admissible(self):
        self.check(fixture(((1, 150, 100, 85), (2, 150, 100, 85),
                            (3, 300, 200, 170))), 'supported', 0.85)

    def test_no_calls_and_no_elapsed_pause_remains_supported(self):
        self.check(fixture(((1, 150, 100, 85), (1, 150, 100, 85),
                            (2, 300, 200, 170))), 'supported', 0.85)

    def test_last_adjacent_interval_also_rejects_phantom_elapsed(self):
        self.check(fixture(((2, 150, 100, 85), (3, 300, 200, 170),
                            (3, 450, 300, 255))), 'inconclusive')

    def test_valid_incomplete_windows_keep_both_verdicts_without_completion(self):
        for final_replay, verdict, ratio in ((170, 'supported', 0.85), (155, 'falsified', 0.70)):
            rows = fixture(((2, 150, 100, 85), (2, 150, 100, 85),
                            (3, 300, 200, final_replay)))
            for data in rows.values():
                data.pop()
            with self.subTest(verdict=verdict):
                self.check(rows, verdict, ratio)
                diagnostic = {**f.DIAGNOSTIC, 'complete': False, 'code': 'TIMEOUT'}
                self.assertFalse(o.completed_four(2, diagnostic, rows, False, True))

    def test_original_bad_middle_105_inside_100_still_rejects(self):
        self.check(fixture(((1, 150, 100, 85), (3, 300, 200, 190),
                            (5, 450, 300, 255))), 'inconclusive')


if __name__ == '__main__':
    unittest.main()
