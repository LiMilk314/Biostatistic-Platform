import tempfile
from pathlib import Path
import unittest
from unittest.mock import patch
from scripts import service_manager as sm


class ServiceManagerTests(unittest.TestCase):
    def test_bad_python_does_not_stop_running_services(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/"app.py").write_text("x = [")
            m = sm.Manager()
            m.state = "ready"
            with patch.object(sm,"ROOT",root),patch.object(m,"stop") as stop:
                with self.assertRaisesRegex(ValueError,"app.py"):
                    m.restart()
                stop.assert_not_called()
                self.assertEqual(m.state,"ready")
                self.assertFalse(m.lock.locked())

    def test_duplicate_restart_does_not_start_another_thread(self):
        m = sm.Manager()
        m.lock.acquire()
        with self.assertRaises(ValueError):
            m.restart()
        m.lock.release()
