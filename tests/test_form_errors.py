import unittest
import app


class FormErrors(unittest.TestCase):
    def test_missing_fields_are_collected(self):
        job, _, errors = app.submit(1,None,{},"Y",[],None,[],"T","","{")
        self.assertIsNone(job)
        self.assertEqual(set(errors),{"dataset","group","continuous","digits","category-orders"})

    def test_filter_and_statistics(self):
        job, _, errors = app.submit(1,{"id":"demo"},{"group":"ARM","continuous":["AGE"],"filter":"ITTFL"},"",[],1,[],"T","","{}")
        self.assertIsNone(job)
        self.assertEqual(set(errors),{"filter-value","statistics"})

    def test_clear_old_result(self):
        _, status, downloads, disabled, errors = app.poll(None,0)
        self.assertTrue(disabled)
        self.assertEqual(downloads,[])

    def test_group_order_tracks_selected_variable_and_preserves_dragged_order(self):
        data = {"values": {"TRT01P": ["A", "B"], "ARM": ["Control", "Treatment"]}}
        state, chips, _ = app.render_group_order(data, {"group": "TRT01P"}, {"variable": "TRT01P", "values": ["B", "A"]})
        self.assertEqual(state["values"], ["B", "A"])
        self.assertEqual([chip.children for chip in chips], ["①B", "②A"])
        changed, _, _ = app.render_group_order(data, {"group": "ARM"}, state)
        self.assertEqual(changed["values"], ["Control", "Treatment"])


if __name__ == "__main__":
    unittest.main()
