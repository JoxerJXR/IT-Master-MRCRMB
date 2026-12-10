import unittest

import snmp_v1


class SnmpBerTests(unittest.TestCase):
    def test_oid_round_trip(self):
        encoded = snmp_v1._oid("1.3.6.1.2.1.1.5.0")
        tag, value, end = snmp_v1._read_tlv(encoded)
        self.assertEqual(tag, 0x06)
        self.assertEqual(end, len(encoded))
        self.assertEqual(snmp_v1._decode_oid(value), "1.3.6.1.2.1.1.5.0")

    def test_octet_string_decode(self):
        self.assertEqual(snmp_v1._decode_value(0x04, b"RouterOS"), "RouterOS")

    def test_integer_decode(self):
        self.assertEqual(snmp_v1._decode_value(0x02, b"\x00\x7f"), 127)

    def test_request_has_sequence_envelope(self):
        packet = snmp_v1._request("readonly", "1.3.6.1.2.1.1.1.0", 0xA0)
        tag, value, end = snmp_v1._read_tlv(packet)
        self.assertEqual(tag, 0x30)
        self.assertEqual(end, len(packet))
        self.assertGreater(len(value), 10)


if __name__ == "__main__":
    unittest.main()
