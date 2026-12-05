import tempfile
import unittest
from pathlib import Path
import server

class Tests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.old=server.DB
        server.DB=Path(self.tmp.name)/"test.sqlite3"
        server.initialize()
    def tearDown(self):
        server.DB=self.old
        self.tmp.cleanup()
    def test_admin_only_trusted_metadata(self):
        self.assertFalse(server.is_admin({"user_metadata":{"wordmaster_admin":True}}))
        self.assertTrue(server.is_admin({"app_metadata":{"wordmaster_admin":True}}))
        self.assertFalse(server.is_admin({"app_metadata":{"wordmaster_admin":"true"}}))
    def test_rate_limit(self):
        for i in range(5):self.assertTrue(server.consume_quota("test-user"))
        self.assertFalse(server.consume_quota("test-user"))
        self.assertTrue(server.consume_quota("other-user"))
    def test_validation(self):
        item={"language":"en","word":"book","translation":"كتاب","topic":"school","level":"A1","published":True}
        self.assertEqual(server.validate_word(item)[-1],1)
        for extra in [{"language":"fake"},{"level":"C3"},{"published":"true"},{"word":""}]:
            with self.assertRaises(ValueError):server.validate_word({**item,**extra})
    def test_disabled_default(self):
        self.assertFalse(server.auth_ready())
        self.assertFalse(server.AI_ENABLED)
        self.assertFalse(server.DELETE_ENABLED)

if __name__=="__main__":unittest.main()
