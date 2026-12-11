import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final Color blue = const Color(0xFF3979F6);
  final Color darkBlue = const Color(0xFF17264A);
  final Color background = const Color(0xFFF3F6FF);
  final Color muted = const Color(0xFF8995AE);

  final List<Map<String, dynamic>> transactions = [
    {
      'title': 'Makan siang',
      'date': 'Hari ini, 12:30',
      'amount': 25000,
      'income': false,
      'icon': Icons.restaurant,
      'color': const Color(0xFFFFA94D),
    },
    {
      'title': 'Uang saku',
      'date': 'Kemarin, 09:15',
      'amount': 500000,
      'income': true,
      'icon': Icons.account_balance_wallet,
      'color': const Color(0xFF42C99A),
    },
    {
      'title': 'Transportasi',
      'date': '8 Desember, 08:00',
      'amount': 15000,
      'income': false,
      'icon': Icons.directions_car,
      'color': const Color(0xFF6595F8),
    },
  ];

  String rupiah(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);

      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return 'Rp${buffer.toString()}';
  }

  String get currentMonth {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    final now = DateTime.now();

    return '${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;

          return Stack(
            children: [
              // Latar belakang dengan lingkaran dekoratif diam.
              Positioned.fill(
                child: _buildBackground(
                  constraints.maxWidth,
                  constraints.maxHeight,
                ),
              ),

              Row(
                children: [
                  // Sidebar hanya muncul di laptop.
                  if (isDesktop) _buildSidebar(),

                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 36 : 20,
                              vertical: 24,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1250,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildHeader(isDesktop),

                                    const SizedBox(height: 24),

                                    _buildMonthSelector(),

                                    const SizedBox(height: 20),

                                    _buildBalanceCard(isDesktop),

                                    const SizedBox(height: 22),

                                    // Laptop: anggaran dan menu berjajar.
                                    // HP: anggaran dan menu bertumpuk.
                                    if (isDesktop)
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: _buildBudgetCard(),
                                          ),
                                          const SizedBox(width: 20),
                                          Expanded(
                                            child: _buildQuickActions(),
                                          ),
                                        ],
                                      )
                                    else ...[
                                      _buildBudgetCard(),
                                      const SizedBox(height: 18),
                                      _buildQuickActions(),
                                    ],

                                    const SizedBox(height: 26),

                                    // Laptop: transaksi dan informasi
                                    // berada berdampingan.
                                    if (isDesktop)
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: _buildTransactions(),
                                          ),
                                          const SizedBox(width: 24),
                                          Expanded(
                                            flex: 2,
                                            child: _buildTipsCard(),
                                          ),
                                        ],
                                      )
                                    else
                                      _buildTransactions(),

                                    const SizedBox(height: 30),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Navigasi bawah hanya muncul di HP/tablet.
                        if (!isDesktop) _buildMobileNavigation(),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  // ==========================================
  // LATAR BELAKANG
  // Lingkaran diam, tidak menggunakan animasi.
  // ==========================================


Widget _buildBackground(double width, double height) {
  return IgnorePointer(
    child: ClipRect(
      child: Stack(
        children: [
          Positioned(
            right: width * 0.08,
            top: height * 0.08,
            child: _backgroundCircle(
              210,
              const Color(0xFF3979F6).withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            left: width * 0.08,
            top: height * 0.32,
            child: _backgroundCircle(
              145,
              const Color(0xFFF2A33A).withValues(alpha: 0.11),
            ),
          ),
          Positioned(
            right: width * 0.24,
            bottom: height * 0.10,
            child: _backgroundCircle(
              240,
              const Color(0xFF635BEB).withValues(alpha: 0.10),
            ),
          ),
          Positioned(
            left: width * 0.55,
            bottom: height * 0.38,
            child: _backgroundCircle(
              105,
              const Color(0xFF39BD9A).withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            left: width * 0.30,
            top: height * 0.70,
            child: _backgroundCircle(
              70,
              const Color(0xFF3979F6).withValues(alpha: 0.10),
            ),
          ),
        ],
      ),
    ),
  );
}


  Widget _backgroundCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _buildHeader(bool isDesktop) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFFE2ECFF),
            borderRadius: BorderRadius.circular(18),
          ),
          alignment: Alignment.center,
          child: const Text(
            '🐱',
            style: TextStyle(fontSize: 28),
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selamat datang kembali!',
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Halo, Teman!',
                style: TextStyle(
                  color: darkBlue,
                  fontSize: isDesktop ? 24 : 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),

        if (isDesktop)
          Text(
            'MoneyNote',
            style: TextStyle(
              color: blue,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),

        const SizedBox(width: 16),

        _iconButton(Icons.notifications_none_rounded),

        if (isDesktop) ...[
          const SizedBox(width: 12),
          _iconButton(Icons.settings_outlined),
        ],
      ],
    );
  }

  Widget _iconButton(IconData icon) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: IconButton(
        onPressed: () {},
        icon: Icon(icon, color: darkBlue),
      ),
    );
  }

  // ==========================================
  // PEMILIH BULAN
  // ==========================================

  Widget _buildMonthSelector() {
    return Row(
      children: [
        Icon(
          Icons.calendar_month_rounded,
          color: blue,
          size: 19,
        ),
        const SizedBox(width: 8),
        Text(
          currentMonth,
          style: TextStyle(
            color: darkBlue,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          Icons.keyboard_arrow_down_rounded,
          color: muted,
        ),
      ],
    );
  }

  // ==========================================
  // KARTU TOTAL SALDO
  // Lingkaran dekoratif tetap diam.
  // ==========================================

  Widget _buildBalanceCard(bool isDesktop) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? 30 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF3979F6),
            Color(0xFF635BEB),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -45,
            child: _circle(
              160,
              Colors.white.withValues(alpha: 0.09),
            ),
          ),

          Positioned(
            right: 80,
            bottom: -70,
            child: _circle(
              140,
              Colors.white.withValues(alpha: 0.07),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Saldo',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Rp2.450.000',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isDesktop ? 36 : 30,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 25),

              Row(
                children: [
                  Expanded(
                    child: _balanceDetail(
                      Icons.south_west_rounded,
                      'Pemasukan',
                      'Rp3.000.000',
                    ),
                  ),

                  const SizedBox(width: 15),

                  Expanded(
                    child: _balanceDetail(
                      Icons.north_east_rounded,
                      'Pengeluaran',
                      'Rp550.000',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  Widget _balanceDetail(
    IconData icon,
    String title,
    String amount,
  ) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.20),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 17,
          ),
        ),

        const SizedBox(width: 9),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),

              const SizedBox(height: 4),

              FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  amount,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // KARTU ANGGARAN
  // ==========================================

  Widget _buildBudgetCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _smallIcon(
                Icons.savings_rounded,
                const Color(0xFFFFF0D7),
                const Color(0xFFF2A33A),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  'Anggaran Bulanan',
                  style: TextStyle(
                    color: darkBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),

              Text(
                '55%',
                style: TextStyle(
                  color: blue,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: const LinearProgressIndicator(
              value: 0.55,
              minHeight: 10,
              backgroundColor: Color(0xFFE8EEFC),
              valueColor: AlwaysStoppedAnimation(
                Color(0xFF3979F6),
              ),
            ),
          ),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Terpakai Rp550.000',
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
              Text(
                'Target Rp1.000.000',
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MENU TAMBAH, STATISTIK, ANGGARAN
  // Tanpa judul Aksi Cepat.
  // ==========================================

  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 20,
      ),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          _quickAction(
            Icons.add_circle_rounded,
            'Tambah',
            const Color(0xFF3979F6),
            const Color(0xFFE8F0FF),
          ),

          _quickAction(
            Icons.bar_chart_rounded,
            'Statistik',
            const Color(0xFF39BD9A),
            const Color(0xFFE5F8F1),
          ),

          _quickAction(
            Icons.savings_rounded,
            'Anggaran',
            const Color(0xFFF2A33A),
            const Color(0xFFFFF2DF),
          ),
        ],
      ),
    );
  }

  Widget _quickAction(
    IconData icon,
    String title,
    Color color,
    Color bg,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(15),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                icon,
                color: color,
                size: 23,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              title,
              style: TextStyle(
                color: darkBlue,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // DAFTAR TRANSAKSI
  // ==========================================

  Widget _buildTransactions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Transaksi Terakhir',
              style: TextStyle(
                color: darkBlue,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),

            TextButton(
              onPressed: () {
                setState(() {
                  selectedIndex = 1;
                });
              },
              child: Text(
                'Lihat semua',
                style: TextStyle(
                  color: blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),
          decoration: _cardDecoration(),
          child: Column(
            children: transactions.map((item) {
              final isIncome = item['income'] as bool;
              final amount = item['amount'] as int;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    _smallIcon(
                      item['icon'] as IconData,
                      (item['color'] as Color)
                          .withValues(alpha: 0.13),
                      item['color'] as Color,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['title'] as String,
                            style: TextStyle(
                              color: darkBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            item['date'] as String,
                            style: TextStyle(
                              color: muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Text(
                      '${isIncome ? '+' : '-'}${rupiah(amount)}',
                      style: TextStyle(
                        color: isIncome
                            ? const Color(0xFF15966E)
                            : const Color(0xFFE36B52),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // KARTU INFORMASI
  // ==========================================

  Widget _buildTipsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EEFF),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🐱',
            style: TextStyle(fontSize: 35),
          ),

          const SizedBox(height: 12),

          Text(
            'Yuk, kelola keuanganmu!',
            style: TextStyle(
              color: darkBlue,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            'Catat setiap pemasukan dan pengeluaran agar keuanganmu lebih teratur.',
            style: TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // KOMPONEN KARTU DAN IKON
  // ==========================================

  Widget _smallIcon(
    IconData icon,
    Color backgroundColor,
    Color iconColor,
  ) {
    return Container(
      width: 43,
      height: 43,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: iconColor,
        size: 21,
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: blue.withValues(alpha: 0.055),
          blurRadius: 18,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  // ==========================================
  // SIDEBAR LAPTOP
  // ==========================================

  Widget _buildSidebar() {
    return Container(
      width: 245,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 30,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '🐱',
                style: TextStyle(fontSize: 32),
              ),

              const SizedBox(width: 10),

              Text(
                'MoneyNote',
                style: TextStyle(
                  color: darkBlue,
                  fontWeight: FontWeight.w800,
                  fontSize: 21,
                ),
              ),
            ],
          ),

          const SizedBox(height: 45),

          Text(
            'MENU UTAMA',
            style: TextStyle(
              color: muted,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),

          const SizedBox(height: 15),

          _sidebarItem(Icons.home_rounded, 'Beranda', 0),
          _sidebarItem(Icons.receipt_long_rounded, 'Transaksi', 1),
          _sidebarItem(Icons.bar_chart_rounded, 'Statistik', 2),
          _sidebarItem(Icons.savings_rounded, 'Anggaran', 3),
          _sidebarItem(Icons.person_rounded, 'Profil', 4),

          const Spacer(),

          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              '🐱  Catat keuanganmu, wujudkan tujuanmu!',
              style: TextStyle(
                color: darkBlue,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(
    IconData icon,
    String title,
    int index,
  ) {
    final active = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            selectedIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFEAF0FF)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: active ? blue : muted,
                size: 21,
              ),

              const SizedBox(width: 13),

              Text(
                title,
                style: TextStyle(
                  color: active ? blue : muted,
                  fontWeight: active
                      ? FontWeight.bold
                      : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // NAVIGASI BAWAH HP
  // ==========================================

  Widget _buildMobileNavigation() {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.09),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          _mobileItem(Icons.home_rounded, 'Beranda', 0),
          _mobileItem(Icons.receipt_long_rounded, 'Transaksi', 1),

          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: blue,
                    borderRadius: BorderRadius.circular(19),
                    boxShadow: [
                      BoxShadow(
                        color: blue.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 31,
                  ),
                ),
              ),
            ),
          ),

          _mobileItem(Icons.bar_chart_rounded, 'Statistik', 2),
          _mobileItem(Icons.person_rounded, 'Profil', 4),
        ],
      ),
    );
  }

  Widget _mobileItem(
    IconData icon,
    String title,
    int index,
  ) {
    final active = selectedIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            selectedIndex = index;
          });
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: active ? blue : muted,
              size: 22,
            ),

            const SizedBox(height: 4),

            Text(
              title,
              style: TextStyle(
                color: active ? blue : muted,
                fontSize: 10,
                fontWeight:
                    active ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
