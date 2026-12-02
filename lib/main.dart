import 'package:flutter/material.dart';
import 'login.dart';
import 'services/battery_service.dart';

const navy = Color(0xFF142D4E);
const blue = Color(0xFF2878C8);
const pageBg = Color(0xFFF4F7FB);
const ink = Color(0xFF172B4D);
const muted = Color(0xFF718096);
const green = Color(0xFF16A36A);
const orange = Color(0xFFE69A25);
const red = Color(0xFFE05252);

const statuses = [
  'Layak',
  'Perlu Diperiksa',
  'Tidak Layak',
];

void main() {
  runApp(const BatteryApp());
}

class BatteryApp extends StatelessWidget {
  const BatteryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sistem Informasi Baterai Copotan Laptop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: pageBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
        ),
        fontFamily: 'Roboto',
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(
              color: Color(0xFFE8EDF4),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const LoginPage(
        dashboard: MainPage(),
      ),
    );
  }
}

// ==========================================
// MODEL DATA BATERAI
// ==========================================

class Battery {
  final int id;
  final String code;
  final String brand;
  final String model;
  final String capacity;
  final String condition;
  final String status;
  final String date;

  Battery({
    required this.id,
    required this.code,
    required this.brand,
    required this.model,
    required this.capacity,
    required this.condition,
    required this.status,
    required this.date,
  });

  factory Battery.fromJson(Map<String, dynamic> json) {
    final status = json['status']?.toString();

    return Battery(
      id: int.tryParse('${json['id']}') ?? 0,
      code: json['kode_baterai']?.toString() ?? '',
      brand: json['merek']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      capacity: json['kapasitas_wh']?.toString() ?? '',
      condition: json['kondisi_fisik']?.toString() ?? '',
      status: statuses.contains(status) ? status! : 'Perlu Diperiksa',
      date: json['created_at']?.toString() ?? '',
    );
  }
}

// ==========================================
// STORE DAN KONEKSI API
// ==========================================

class Store extends ChangeNotifier {
  List<Battery> batteries = [];
  List<Map<String, dynamic>> inspections = [];
  List<Map<String, dynamic>> histories = [];

  bool _disposed = false;
  bool busy = false;

  Future<void> load() async {
    final results = await Future.wait([
      BatteryService.getBaterai(),
      BatteryService.getPengecekan(),
      BatteryService.getRiwayat(),
    ]);

    if (_disposed) return;

    batteries = results[0].map((item) => Battery.fromJson(item)).toList();

    inspections = results[1];
    histories = results[2];

    notifyListeners();
  }

  Future<void> mutate(
    Future<dynamic> Function() action,
  ) async {
    if (busy) {
      throw Exception('Proses lain sedang berjalan');
    }

    busy = true;

    if (!_disposed) notifyListeners();

    try {
      await action();

      try {
        await load();
      } catch (_) {
        throw Exception(
          'Perubahan tersimpan, tetapi refresh gagal. '
          'Tekan tombol refresh.',
        );
      }
    } finally {
      busy = false;

      if (!_disposed) notifyListeners();
    }
  }

  Future<void> add(Map<String, dynamic> data) async {
    await mutate(
      () => BatteryService.tambahBaterai(data),
    );
  }

  Future<void> edit(Map<String, dynamic> data) async {
    await mutate(
      () => BatteryService.editBaterai(data),
    );
  }

  Future<void> remove(int id) async {
    await mutate(
      () => BatteryService.hapusBaterai(id),
    );
  }

  Future<void> inspect({
    required int id,
    required String result,
    required String note,
  }) async {
    await mutate(
      () => BatteryService.simpanPengecekan(
        bateraiId: id,
        hasil: result,
        catatan: note,
      ),
    );
  }

  int get total => batteries.length;

  int get ready => batteries.where((b) => b.status == 'Layak').length;

  int get pending =>
      batteries.where((b) => b.status == 'Perlu Diperiksa').length;

  int get bad => batteries.where((b) => b.status == 'Tidak Layak').length;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

// ==========================================
// HALAMAN UTAMA
// ==========================================

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final Store store = Store();

  int page = 0;
  bool loading = true;
  String? error;

  static const titles = [
    'Dashboard',
    'Data Baterai',
    'Pengecekan',
    'Riwayat',
    'Laporan',
  ];

  static const subtitles = [
    'Ringkasan informasi dan kondisi inventaris baterai.',
    'Kelola seluruh data baterai copotan laptop.',
    'Catat hasil pemeriksaan kondisi baterai.',
    'Lihat seluruh aktivitas pengelolaan baterai.',
    'Ringkasan dan rekapitulasi data baterai.',
  ];

  static const icons = [
    Icons.space_dashboard_rounded,
    Icons.inventory_2_rounded,
    Icons.fact_check_rounded,
    Icons.history_rounded,
    Icons.analytics_rounded,
  ];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    if (!mounted || store.busy) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      await store.load();
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  void logout() {
    if (store.busy) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginPage(
          dashboard: MainPage(),
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Mengambil data dari MySQL...'),
            ],
          ),
        ),
      );
    }

    if (error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.cloud_off,
                  color: red,
                  size: 70,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Gagal mengambil data',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  error!,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: loadData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
                TextButton(
                  onPressed: logout,
                  child: const Text('Kembali ke Login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 850;

            final views = [
              Dashboard(store),
              Inventory(store),
              InspectionPage(store),
              HistoryPage(store),
              Reports(store),
            ];

            return Scaffold(
              drawer: wide
                  ? null
                  : Drawer(
                      child: buildSidebar(
                        closeDrawer: true,
                      ),
                    ),
              body: Row(
                children: [
                  if (wide) buildSidebar(),
                  Expanded(
                    child: Column(
                      children: [
                        buildTopBar(wide),
                        if (store.busy) const LinearProgressIndicator(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            28,
                            24,
                            28,
                            8,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titles[page],
                                  style: const TextStyle(
                                    fontSize: 27,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  subtitles[page],
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: views[page],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: wide
                  ? null
                  : NavigationBar(
                      selectedIndex: page,
                      onDestinationSelected: (value) {
                        if (!store.busy) {
                          setState(() => page = value);
                        }
                      },
                      destinations: List.generate(
                        titles.length,
                        (i) => NavigationDestination(
                          icon: Icon(icons[i]),
                          label: i == 1
                              ? 'Data'
                              : i == 2
                                  ? 'Cek'
                                  : titles[i],
                        ),
                      ),
                    ),
            );
          },
        );
      },
    );
  }

  // ==========================================
  // SIDEBAR
  // ==========================================

  Widget buildSidebar({bool closeDrawer = false}) {
    return Container(
      width: 238,
      color: navy,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                22,
                28,
                18,
                30,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: .13,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.battery_charging_full_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BATTERY',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          'MANAGEMENT',
                          style: TextStyle(
                            color: Color(0xFFB8CBE0),
                            fontSize: 10,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 0, 0, 12),
              child: Text(
                'MENU UTAMA',
                style: TextStyle(
                  color: Color(0xFF8FA8C4),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            ...List.generate(titles.length, (i) {
              final active = page == i;

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () {
                    if (store.busy) return;

                    setState(() => page = i);

                    if (closeDrawer) {
                      Navigator.pop(context);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: active ? blue : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icons[i],
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 13),
                        Text(
                          titles[i],
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight:
                                active ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: .08,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.storage,
                      color: Colors.white70,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Database MySQL',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                20,
              ),
              child: ListTile(
                onTap: store.busy ? null : logout,
                leading: const Icon(
                  Icons.logout,
                  color: Colors.white,
                ),
                title: const Text(
                  'Keluar',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TOP BAR
  // ==========================================

  Widget buildTopBar(bool wide) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFE8EDF4),
          ),
        ),
      ),
      child: Row(
        children: [
          if (!wide)
            Builder(
              builder: (context) {
                return IconButton(
                  onPressed: () {
                    Scaffold.of(context).openDrawer();
                  },
                  icon: const Icon(Icons.menu),
                );
              },
            ),
          const Icon(
            Icons.battery_charging_full_rounded,
            color: blue,
            size: 27,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Sistem Informasi Baterai Copotan Laptop',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh data',
            onPressed: store.busy ? null : loadData,
            icon: const Icon(Icons.refresh, color: blue),
          ),
          if (wide) ...[
            const Icon(
              Icons.calendar_today_outlined,
              color: muted,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              today(),
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 18),
          ],
          const CircleAvatar(
            backgroundColor: Color(0xFFEAF2FC),
            child: Icon(
              Icons.person_outline,
              color: blue,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// PADDING HALAMAN
// ==========================================

class Pad extends StatelessWidget {
  final Widget child;

  const Pad(this.child, {super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        28,
        18,
        28,
        28,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 1250,
          ),
          child: child,
        ),
      ),
    );
  }
}

// ==========================================
// DASHBOARD
// ==========================================

class Dashboard extends StatelessWidget {
  final Store s;

  const Dashboard(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final percent = s.total == 0 ? 0 : (s.ready / s.total * 100).round();

    final latest = [...s.batteries]..sort((a, b) => b.id.compareTo(a.id));

    return Pad(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Statistics(s),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 760;

              return Wrap(
                spacing: 15,
                runSpacing: 15,
                children: [
                  SizedBox(
                    width: wide ? (c.maxWidth - 15) * .58 : c.maxWidth,
                    child: Panel(
                      title: 'Komposisi Kondisi Baterai',
                      subtitle: 'Jumlah baterai berdasarkan status',
                      child: SizedBox(
                        height: 230,
                        child: StatusChart(
                          ready: s.ready,
                          pending: s.pending,
                          bad: s.bad,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: wide ? (c.maxWidth - 15) * .42 : c.maxWidth,
                    child: Panel(
                      title: 'Ringkasan Inventaris',
                      subtitle: 'Informasi keseluruhan data',
                      child: Column(
                        children: [
                          summaryRow(
                            'Total data baterai',
                            '${s.total}',
                            Icons.inventory_2_outlined,
                          ),
                          summaryRow(
                            'Persentase layak',
                            '$percent%',
                            Icons.trending_up,
                          ),
                          summaryRow(
                            'Total pengecekan',
                            '${s.inspections.length}',
                            Icons.fact_check_outlined,
                          ),
                          summaryRow(
                            'Sumber data',
                            'MySQL',
                            Icons.storage,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Panel(
            title: 'Data Baterai Terbaru',
            subtitle: 'Daftar inventaris dari database MySQL',
            trailing: Text(
              '${s.total} data',
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
            child: BatteryTable(
              latest.take(5).toList(),
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'Data bersumber dari database MySQL.',
            style: TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget summaryRow(
    String label,
    String value,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: blue, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: ink,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// KARTU STATISTIK
// ==========================================

class Statistics extends StatelessWidget {
  final Store s;

  const Statistics(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 15,
      runSpacing: 15,
      children: [
        StatCard(
          title: 'Total Baterai',
          value: s.total,
          icon: Icons.battery_full_rounded,
          color: blue,
          caption: 'Seluruh inventaris',
        ),
        StatCard(
          title: 'Layak Digunakan',
          value: s.ready,
          icon: Icons.check_circle_rounded,
          color: green,
          caption: 'Kondisi baik',
        ),
        StatCard(
          title: 'Perlu Diperiksa',
          value: s.pending,
          icon: Icons.pending_actions_rounded,
          color: orange,
          caption: 'Menunggu pemeriksaan',
        ),
        StatCard(
          title: 'Tidak Layak',
          value: s.bad,
          icon: Icons.cancel_rounded,
          color: red,
          caption: 'Tidak direkomendasikan',
        ),
      ],
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final int value;
  final IconData icon;
  final Color color;
  final String caption;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 245,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(height: 17),
              Text(
                '$value',
                style: const TextStyle(
                  color: ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: ink,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                caption,
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// PANEL
// ==========================================

class Panel extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  const Panel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

// ==========================================
// GRAFIK DONUT
// ==========================================

class StatusChart extends StatelessWidget {
  final int ready;
  final int pending;
  final int bad;

  const StatusChart({
    super.key,
    required this.ready,
    required this.pending,
    required this.bad,
  });

  @override
  Widget build(BuildContext context) {
    final total = ready + pending + bad;

    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Center(
            child: SizedBox(
              width: 170,
              height: 170,
              child: CustomPaint(
                painter: DonutPainter(
                  values: [ready, pending, bad],
                  colors: const [green, orange, red],
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$total',
                        style: const TextStyle(
                          fontSize: 30,
                          color: ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Baterai',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              legend('Layak', ready, green),
              legend('Perlu Diperiksa', pending, orange),
              legend('Tidak Layak', bad, red),
            ],
          ),
        ),
      ],
    );
  }

  Widget legend(
    String label,
    int value,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              color: ink,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class DonutPainter extends CustomPainter {
  final List<int> values;
  final List<Color> colors;

  DonutPainter({
    required this.values,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);

    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius = (size.shortestSide - 20) / 2;

    if (radius <= 0) return;

    final background = Paint()
      ..color = const Color(0xFFEDF1F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18;

    canvas.drawCircle(center, radius, background);

    if (total == 0) return;

    double start = -1.570796;

    for (int i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;

      final sweep = values[i] / total * 6.283185;

      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(
          center: center,
          radius: radius,
        ),
        start,
        sweep > .035 ? sweep - .035 : sweep,
        false,
        paint,
      );

      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter oldDelegate) {
    return true;
  }
}

// ==========================================
// HALAMAN DATA BATERAI
// ==========================================

class Inventory extends StatefulWidget {
  final Store s;

  const Inventory(this.s, {super.key});

  @override
  State<Inventory> createState() => _InventoryState();
}

class _InventoryState extends State<Inventory> {
  String search = '';
  String filter = 'Semua Status';

  Future<void> openForm([Battery? battery]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BatteryForm(
        store: widget.s,
        battery: battery,
      ),
    );

    if (!mounted) return;

    if (saved == true) {
      showMessage(
        context,
        battery == null
            ? 'Data baterai berhasil ditambahkan'
            : 'Data baterai berhasil diperbarui',
      );
    }
  }

  Future<void> deleteBattery(Battery battery) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text(
          'Apakah kamu yakin ingin menghapus '
          '${battery.code} - ${battery.brand}?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: red,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await widget.s.remove(battery.id);

      if (!mounted) return;

      showMessage(
        context,
        'Data baterai berhasil dihapus',
      );
    } catch (e) {
      if (!mounted) return;

      showMessage(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.s.batteries.where((b) {
      final keyword = '${b.code} ${b.brand} ${b.model}'.toLowerCase();

      final matches = keyword.contains(
        search.toLowerCase(),
      );

      final statusMatch = filter == 'Semua Status' || b.status == filter;

      return matches && statusMatch;
    }).toList();

    return Pad(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 20,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Daftar Inventaris Baterai',
                style: TextStyle(
                  color: ink,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              FilledButton.icon(
                onPressed: widget.s.busy ? null : () => openForm(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Baterai'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 310,
                    child: TextField(
                      onChanged: (value) {
                        setState(() => search = value);
                      },
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Cari kode, merek, atau model',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: filter,
                      decoration: const InputDecoration(
                        labelText: 'Filter Status',
                        prefixIcon: Icon(Icons.filter_list),
                      ),
                      items: [
                        'Semua Status',
                        ...statuses,
                      ].map((value) {
                        return DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          filter = value ?? 'Semua Status';
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(15),
                    child: Text(
                      '${list.length} data ditemukan',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Panel(
            title: 'Data Baterai',
            subtitle: 'Informasi baterai yang tersimpan di MySQL',
            child: BatteryTable(
              list,
              onEdit: openForm,
              onDelete: deleteBattery,
              busy: widget.s.busy,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// FORM TAMBAH DAN EDIT BATERAI
// ==========================================

class BatteryForm extends StatefulWidget {
  final Store store;
  final Battery? battery;

  const BatteryForm({
    super.key,
    required this.store,
    this.battery,
  });

  @override
  State<BatteryForm> createState() => _BatteryFormState();
}

class _BatteryFormState extends State<BatteryForm> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController code;
  late final TextEditingController brand;
  late final TextEditingController model;
  late final TextEditingController capacity;
  late final TextEditingController condition;

  late String status;

  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();

    final b = widget.battery;

    code = TextEditingController(text: b?.code ?? '');
    brand = TextEditingController(text: b?.brand ?? '');
    model = TextEditingController(text: b?.model ?? '');
    capacity = TextEditingController(
      text: b?.capacity ?? '',
    );
    condition = TextEditingController(
      text: b?.condition ?? '',
    );

    status = b?.status ?? 'Perlu Diperiksa';
  }

  @override
  void dispose() {
    code.dispose();
    brand.dispose();
    model.dispose();
    capacity.dispose();
    condition.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;

    if (!formKey.currentState!.validate()) return;

    setState(() {
      saving = true;
      error = null;
    });

    final data = <String, dynamic>{
      'kode_baterai': code.text.trim(),
      'merek': brand.text.trim(),
      'model': model.text.trim(),
      'kapasitas_wh': double.parse(
        capacity.text.trim().replaceAll(',', '.'),
      ),
      'kondisi_fisik': condition.text.trim(),
      'status': status,
    };

    try {
      if (widget.battery == null) {
        await widget.store.add(data);
      } else {
        data['id'] = widget.battery!.id;
        await widget.store.edit(data);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      final message = e.toString();

      if (message.contains('Perubahan tersimpan')) {
        Navigator.pop(context, false);
        return;
      }

      setState(() {
        error = message;
        saving = false;
      });
    }
  }

  Widget field(
    String label,
    TextEditingController controller, {
    bool requiredField = true,
    int maxLength = 100,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        enabled: !saving,
        maxLength: maxLength,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
        ),
        validator: (value) {
          if (requiredField && (value == null || value.trim().isEmpty)) {
            return '$label wajib diisi';
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        title: Text(
          widget.battery == null ? 'Tambah Baterai' : 'Edit Baterai',
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  field(
                    'Kode Baterai',
                    code,
                    maxLength: 20,
                  ),
                  field('Merek', brand),
                  field('Model', model),
                  TextFormField(
                    controller: capacity,
                    enabled: !saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Kapasitas',
                      suffixText: 'Wh',
                    ),
                    validator: (value) {
                      final number = double.tryParse(
                        (value ?? '').replaceAll(',', '.'),
                      );

                      if (number == null ||
                          !number.isFinite ||
                          number <= 0 ||
                          number > 99999999.99) {
                        return 'Masukkan kapasitas yang valid';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  field(
                    'Kondisi Fisik',
                    condition,
                    requiredField: false,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Status Baterai',
                    ),
                    items: statuses.map((value) {
                      return DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: saving
                        ? null
                        : (value) {
                            setState(() {
                              status = value!;
                            });
                          },
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 15),
                    Text(
                      error!,
                      style: const TextStyle(color: red),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            onPressed: saving ? null : save,
            icon: saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.save),
            label: Text(
              saving ? 'Menyimpan...' : 'Simpan',
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// TABEL BATERAI
// ==========================================

class BatteryTable extends StatelessWidget {
  final List<Battery> items;
  final void Function(Battery)? onEdit;
  final void Function(Battery)? onDelete;
  final bool busy;

  const BatteryTable(
    this.items, {
    super.key,
    this.onEdit,
    this.onDelete,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(25),
        child: Center(
          child: Text('Belum ada data baterai'),
        ),
      );
    }

    final hasActions = onEdit != null || onDelete != null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(
          const Color(0xFFF5F8FC),
        ),
        headingTextStyle: const TextStyle(
          color: muted,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
        dataTextStyle: const TextStyle(
          color: ink,
          fontSize: 12,
        ),
        columnSpacing: 25,
        columns: [
          const DataColumn(label: Text('NO')),
          const DataColumn(label: Text('KODE')),
          const DataColumn(label: Text('MEREK')),
          const DataColumn(label: Text('MODEL')),
          const DataColumn(label: Text('KAPASITAS')),
          const DataColumn(label: Text('KONDISI FISIK')),
          const DataColumn(label: Text('STATUS')),
          if (hasActions) const DataColumn(label: Text('AKSI')),
        ],
        rows: List.generate(items.length, (index) {
          final b = items[index];

          return DataRow(
            cells: [
              DataCell(Text('${index + 1}')),
              DataCell(
                Text(
                  b.code,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              DataCell(Text(b.brand)),
              DataCell(Text(b.model)),
              DataCell(Text('${b.capacity} Wh')),
              DataCell(
                Text(
                  b.condition.isEmpty ? 'Belum dicatat' : b.condition,
                ),
              ),
              DataCell(StatusBadge(b.status)),
              if (hasActions)
                DataCell(
                  Row(
                    children: [
                      if (onEdit != null)
                        IconButton(
                          onPressed: busy ? null : () => onEdit!(b),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: blue,
                          ),
                          tooltip: 'Edit',
                        ),
                      if (onDelete != null)
                        IconButton(
                          onPressed: busy ? null : () => onDelete!(b),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: red,
                          ),
                          tooltip: 'Hapus',
                        ),
                    ],
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}

// ==========================================
// STATUS BATERAI
// ==========================================

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = status == 'Layak'
        ? green
        : status == 'Tidak Layak'
            ? red
            : orange;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ==========================================
// HALAMAN PENGECEKAN
// ==========================================

class InspectionPage extends StatefulWidget {
  final Store s;

  const InspectionPage(this.s, {super.key});

  @override
  State<InspectionPage> createState() => _InspectionPageState();
}

class _InspectionPageState extends State<InspectionPage> {
  final formKey = GlobalKey<FormState>();
  final note = TextEditingController();

  int? selectedId;
  String result = 'Perlu Diperiksa';
  bool saving = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || widget.s.busy) return;

    if (!formKey.currentState!.validate()) return;

    if (selectedId == null) return;

    setState(() => saving = true);

    try {
      await widget.s.inspect(
        id: selectedId!,
        result: result,
        note: note.text.trim(),
      );

      if (!mounted) return;

      note.clear();

      setState(() {
        selectedId = null;
        result = 'Perlu Diperiksa';
      });

      formKey.currentState?.reset();

      showMessage(
        context,
        'Pengecekan berhasil disimpan '
        'dan status baterai diperbarui',
      );
    } catch (e) {
      if (!mounted) return;

      showMessage(
        context,
        e.toString(),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected =
        widget.s.batteries.where((b) => b.id == selectedId).firstOrNull;

    return Pad(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Panel(
            title: 'Formulir Pemeriksaan',
            subtitle: 'Pilih baterai dan masukkan hasil pemeriksaan',
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: selected?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Baterai',
                      prefixIcon: Icon(Icons.battery_full),
                    ),
                    items: widget.s.batteries.map((b) {
                      return DropdownMenuItem(
                        value: b.id,
                        child: Text(
                          '${b.code} - ${b.brand} ${b.model}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: saving
                        ? null
                        : (value) {
                            setState(() {
                              selectedId = value;
                            });
                          },
                    validator: (value) {
                      if (value == null) {
                        return 'Pilih baterai terlebih dahulu';
                      }

                      return null;
                    },
                  ),
                  if (selected != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Kapasitas: ${selected.capacity} Wh',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Kondisi fisik: '
                      '${selected.condition.isEmpty ? "Belum dicatat" : selected.condition}',
                    ),
                    const SizedBox(height: 8),
                    StatusBadge(selected.status),
                  ],
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    initialValue: result,
                    decoration: const InputDecoration(
                      labelText: 'Hasil Pengecekan',
                      prefixIcon: Icon(Icons.fact_check),
                    ),
                    items: statuses.map((value) {
                      return DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: saving
                        ? null
                        : (value) {
                            setState(() => result = value!);
                          },
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: note,
                    enabled: !saving,
                    maxLines: 4,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Pemeriksaan',
                      hintText: 'Masukkan catatan kondisi baterai',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed:
                        saving || widget.s.busy || widget.s.batteries.isEmpty
                            ? null
                            : save,
                    icon: const Icon(Icons.save),
                    label: Text(
                      saving ? 'Menyimpan...' : 'Simpan Pengecekan',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            title: 'Hasil Pengecekan',
            subtitle: '${widget.s.inspections.length} pemeriksaan tersimpan',
            child: InspectionTable(
              widget.s.inspections,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// TABEL PENGECEKAN
// ==========================================

class InspectionTable extends StatelessWidget {
  final List<Map<String, dynamic>> items;

  const InspectionTable(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Belum ada hasil pengecekan'),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(
          const Color(0xFFF5F8FC),
        ),
        columns: const [
          DataColumn(label: Text('NO')),
          DataColumn(label: Text('KODE')),
          DataColumn(label: Text('MEREK')),
          DataColumn(label: Text('HASIL')),
          DataColumn(label: Text('CATATAN')),
          DataColumn(label: Text('TANGGAL')),
        ],
        rows: List.generate(items.length, (i) {
          final item = items[i];

          return DataRow(
            cells: [
              DataCell(Text('${i + 1}')),
              DataCell(
                Text('${item['kode_baterai'] ?? '-'}'),
              ),
              DataCell(
                Text('${item['merek'] ?? '-'}'),
              ),
              DataCell(
                StatusBadge('${item['hasil'] ?? '-'}'),
              ),
              DataCell(
                SizedBox(
                  width: 220,
                  child: Text(
                    '${item['catatan'] ?? '-'}',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                onTap: () {
                  showDetail(
                    context,
                    'Catatan Pemeriksaan',
                    '${item['catatan'] ?? '-'}',
                  );
                },
              ),
              DataCell(
                Text(
                  '${item['tanggal_pengecekan'] ?? '-'}',
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ==========================================
// HALAMAN RIWAYAT
// ==========================================

class HistoryPage extends StatefulWidget {
  final Store s;

  const HistoryPage(this.s, {super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final items = widget.s.histories.where((item) {
      final keyword = '${item['aktivitas']} ${item['keterangan']} '
              '${item['kode_baterai']}'
          .toLowerCase();

      return keyword.contains(search.toLowerCase());
    }).toList();

    return Pad(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Panel(
            title: 'Riwayat Aktivitas',
            subtitle: 'Catatan aktivitas pengelolaan baterai',
            child: Column(
              children: [
                TextField(
                  onChanged: (value) {
                    setState(() => search = value);
                  },
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari aktivitas atau kode baterai',
                  ),
                ),
                const SizedBox(height: 20),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(25),
                    child: Text('Belum ada riwayat'),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        const Color(0xFFF5F8FC),
                      ),
                      columns: const [
                        DataColumn(label: Text('NO')),
                        DataColumn(label: Text('KODE')),
                        DataColumn(label: Text('AKTIVITAS')),
                        DataColumn(label: Text('KETERANGAN')),
                        DataColumn(label: Text('TANGGAL')),
                      ],
                      rows: List.generate(items.length, (i) {
                        final item = items[i];

                        return DataRow(
                          cells: [
                            DataCell(Text('${i + 1}')),
                            DataCell(
                              Text(
                                '${item['kode_baterai'] ?? '-'}',
                              ),
                            ),
                            DataCell(
                              Text(
                                '${item['aktivitas'] ?? '-'}',
                              ),
                            ),
                            DataCell(
                              SizedBox(
                                width: 300,
                                child: Text(
                                  '${item['keterangan'] ?? '-'}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              onTap: () {
                                showDetail(
                                  context,
                                  'Detail Aktivitas',
                                  '${item['keterangan'] ?? '-'}',
                                );
                              },
                            ),
                            DataCell(
                              Text(
                                '${item['tanggal'] ?? '-'}',
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// HALAMAN LAPORAN
// ==========================================

class Reports extends StatelessWidget {
  final Store s;

  const Reports(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    return Pad(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Statistics(s),
          const SizedBox(height: 20),
          Panel(
            title: 'Rekapitulasi Data Baterai',
            subtitle: 'Jumlah baterai berdasarkan status kelayakan',
            child: Column(
              children: [
                reportLine(
                  'Layak',
                  s.ready,
                  s.total,
                  green,
                ),
                reportLine(
                  'Perlu Diperiksa',
                  s.pending,
                  s.total,
                  orange,
                ),
                reportLine(
                  'Tidak Layak',
                  s.bad,
                  s.total,
                  red,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            title: 'Laporan Inventaris',
            subtitle: 'Seluruh data baterai dari MySQL',
            child: BatteryTable(s.batteries),
          ),
          const SizedBox(height: 20),
          Panel(
            title: 'Laporan Pengecekan',
            subtitle: 'Total pemeriksaan: ${s.inspections.length}',
            child: InspectionTable(s.inspections),
          ),
        ],
      ),
    );
  }

  Widget reportLine(
    String label,
    int value,
    int total,
    Color color,
  ) {
    final ratio = total == 0 ? 0.0 : value / total;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: ink,
                  ),
                ),
              ),
              Text(
                '$value dari $total',
                style: const TextStyle(color: muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              color: color,
              backgroundColor: const Color(0xFFEDF1F6),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// PESAN NOTIFIKASI
// ==========================================

void showMessage(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? red : green,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

void showDetail(
  BuildContext context,
  String title,
  String content,
) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Text(content),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

// ==========================================
// FORMAT TANGGAL
// ==========================================

String today() {
  final d = DateTime.now();

  return '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.year}';
}
