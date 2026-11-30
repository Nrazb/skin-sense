const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String _two(int n) => n.toString().padLeft(2, '0');

/// "Hari ini, 14:20 WIB" atau "12 Okt 2024, 09:15 WIB".
String formatScanTime(DateTime d) {
  final now = DateTime.now();
  final time = '${_two(d.hour)}:${_two(d.minute)} WIB';
  final today = d.year == now.year && d.month == now.month && d.day == now.day;
  return today ? 'Hari ini, $time' : '${d.day} ${_months[d.month - 1]} ${d.year}, $time';
}

bool isNewScan(DateTime d) => DateTime.now().difference(d).inHours < 24;

/// 89000 menjadi "Rp89.000".
String formatRupiah(int value) =>
    'Rp${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
