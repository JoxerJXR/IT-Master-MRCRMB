import 'package:flutter_test/flutter_test.dart';
import 'package:it_master/network_scan_utils.dart';

void main() {
  group('NetworkAddressRange', () {
    test('calculates /24 hosts and excludes local address', () {
      final range = NetworkAddressRange.from('192.168.1.15', '255.255.255.0');
      final hosts = range.hosts('192.168.1.15');
      expect(range.hostCount, 254);
      expect(hosts, hasLength(253));
      expect(hosts.first, '192.168.1.1');
      expect(hosts.last, '192.168.1.254');
      expect(hosts, isNot(contains('192.168.1.15')));
    });

    test('rejects non-contiguous masks', () {
      expect(() => NetworkAddressRange.from('192.168.1.2', '255.0.255.0'), throwsFormatException);
    });

    test('rejects excessive subnet size', () {
      expect(() => NetworkAddressRange.from('10.0.0.2', '255.0.0.0'), throwsFormatException);
    });
  });

  test('parses valid ARP records and ignores incomplete records', () {
    final entries = parseArpTable([
      'IP address HW type Flags HW address Mask Device',
      '192.168.1.1 0x1 0x2 aa:bb:cc:dd:ee:ff * wlan0',
      '192.168.1.2 0x1 0x0 00:00:00:00:00:00 * wlan0',
      'bad record',
    ]);
    expect(entries, hasLength(1));
    expect(entries.single.mac, 'aa:bb:cc:dd:ee:ff');
  });

  test('calculates latency and loss from successful and failed samples', () {
    final summary = LatencySummary.fromSamples([10, null, 20, 30, null]);
    expect(summary.successes, 3);
    expect(summary.lossPercent, 40);
    expect(summary.minMs, 10);
    expect(summary.averageMs, 20);
    expect(summary.maxMs, 30);
  });
}
