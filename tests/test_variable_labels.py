import base64
import unittest
from variable_labels import parse_dictionary, header_tooltips


def content(text):
    return "data:text/plain;base64," + base64.b64encode(text.encode("utf-8")).decode()


class DictionaryTests(unittest.TestCase):
    def test_missing_and_unknown_labels(self):
        labels = parse_dictionary(content("\ufeffvariable,label\nAGE,Age\nSEX,\nX,Unused\n"),"vars.csv")
        self.assertEqual(header_tooltips(["AGE","SEX","RACE"],labels),
                         {"AGE":{"value":"Age","type":"text"}})

    def test_json_null_and_plain_text(self):
        labels = parse_dictionary(content('[{"variable":"AGE","label":"<b>Age</b>"},{"variable":"SEX","label":null}]'),"vars.json")
        self.assertEqual(header_tooltips(["AGE","SEX"],labels)["AGE"]["type"],"text")
        self.assertNotIn("SEX",header_tooltips(["AGE","SEX"],labels))

    def test_invalid_and_duplicate(self):
        for text in ["name,label\nAGE,Age", "variable,label\nAGE,Age\nAGE,Other"]:
            with self.assertRaises(ValueError):
                parse_dictionary(content(text),"vars.csv")


if __name__ == "__main__":
    unittest.main()
