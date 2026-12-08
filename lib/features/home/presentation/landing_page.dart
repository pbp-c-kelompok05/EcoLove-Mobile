import 'package:material_ui/material_ui.dart';

import '../../auth/data/auth_service.dart';
import '../../auth/pages/login_page.dart';
import '../../auth/pages/profile_page.dart';
import '../../items/screens/marketplace_page.dart';
import '../../education/presentation/pages/education_page.dart';
import '../../events/presentation/pages/events_page.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _homeKey = GlobalKey();
  final GlobalKey _marketplaceKey = GlobalKey();
  final GlobalKey _eventsKey = GlobalKey();

  bool _isLoggedIn = false;

  static const Color green = Color(0xFF287D35);
  static const Color cream = Color(0xFFFAF7F0);
  static const Color mint = Color(0xFFD1EFCF);
  static const Color ink = Color(0xFF1F3024);

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (mounted) {
      setState(() => _isLoggedIn = loggedIn);
    }
  }

  Future<void> _goTo(GlobalKey key) async {
    final target = key.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      alignment: 0,
    );
  }

  Future<void> _openAuthOrProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _isLoggedIn ? const ProfilePage() : const LoginPage(),
      ),
    );
    await _checkLoginStatus();
  }

  Future<void> _openProtectedMarketplace() async {
    if (_isLoggedIn) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const MarketplacePage(),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
    );
    await _checkLoginStatus();
  }

  void _openEvents() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EventsPage()),
    );
  }

  void _openEducation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EducationPage()),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              _buildHero(),
              _buildMarketplace(),
              _buildCommunity(),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      key: _homeKey,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF102719), Color(0xFF347C38)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 17),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'EcoLove',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 5),
              Image.asset(
                'assets/images/ecolove_logo.png',
                width: 31,
                height: 31,
                fit: BoxFit.contain,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _navItem('Home', () => _goTo(_homeKey)),
              _navItem('Marketplace', () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MarketplacePage(),
                  ),
                );
              }),
              _navItem('Events', _openEvents),
              _navItem('Education', _openEducation),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _openAuthOrProfile,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: green,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _isLoggedIn ? 'Profile' : 'Login',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return SizedBox(
      height: 680,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/22.jpg', fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.20),
                  Colors.black.withValues(alpha: 0.68),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Container(width: 25, height: 1, color: Colors.white),
                    const SizedBox(width: 9),
                    const Text(
                      'S U S T A I N A B L E  M A R K E T P L A C E',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Love Me\nAgain.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 60,
                    height: 0.92,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.8,
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'Give pre-loved items a second life and\nmake sustainable choices together with\nEcoLove.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 28),
                _heroButton(
                  label: 'EXPLORE MARKETPLACE',
                  filled: true,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MarketplacePage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _heroButton(
                  label: 'SELL AN ITEM',
                  filled: false,
                  onTap: _openProtectedMarketplace,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroButton({
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 68,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: filled ? green : Colors.transparent,
          foregroundColor: Colors.white,
          side: BorderSide(
            color: filled ? green : Colors.white.withValues(alpha: 0.75),
            width: 1,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const Icon(Icons.north_east, size: 13),
          ],
        ),
      ),
    );
  }

  Widget _buildMarketplace() {
    final products = <_Product>[
      const _Product('assets/images/1.jpg'),
      const _Product('assets/images/9.jpg'),
      const _Product('assets/images/2.jpg'),
      const _Product('assets/images/10.jpg'),
      const _Product('assets/images/3.jpg'),
      const _Product('assets/images/11.jpg'),
      const _Product('assets/images/4.jpg'),
      const _Product('assets/images/12.jpg'),
      const _Product('assets/images/5.jpg'),
      const _Product('assets/images/13.jpg'),
      const _Product('assets/images/6.jpg'),
      const _Product('assets/images/14.jpg'),
      const _Product('assets/images/7.jpg'),
      const _Product('assets/images/15.jpg'),
      const _Product('assets/images/8.jpg'),
      const _Product('assets/images/16.jpg'),
      const _Product('assets/images/18.jpg'),
      const _Product('assets/images/19.jpg'),
      const _Product('assets/images/20.jpg'),
      const _Product('assets/images/21.jpg'),
    ];

    return Container(
      key: _marketplaceKey,
      color: cream,
      padding: const EdgeInsets.only(top: 60, bottom: 62),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(top: 0, left: -5, child: _outlineWord('LOVE AGAIN', 76)),
          Positioned(
            bottom: 0,
            left: -5,
            child: _outlineWord('LOVE AGAIN', 76),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 42),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'MARKETPLACE',
                    style: TextStyle(
                      color: Color(0xFF657568),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'Find Something to\nLove Again',
                    style: TextStyle(
                      color: ink,
                      fontSize: 36,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'Discover secondhand and sustainable\nproducts from the EcoLove community.',
                    style: TextStyle(
                      color: Color(0xFF68766B),
                      fontSize: 15,
                      height: 1.55,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _MarketplaceMarquee(
                  products: products,
                  onTap: _openMarketplace,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openMarketplace() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MarketplacePage()),
    );
  }


  Widget _outlineWord(String text, double fontSize) {
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -2,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFD1EFCF),
      ),
    );
  }


    Widget _buildCommunity() {
      final events = [
        'assets/images/18.jpg',
        'assets/images/19.jpg',
        'assets/images/20.jpg',
        'assets/images/21.jpg',
      ];

      return Container(
        key: _eventsKey,
        color: mint,
        padding: const EdgeInsets.fromLTRB(20, 78, 20, 65),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'COMMUNITY',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Join Sustainable\nActivities',
              style: TextStyle(
                fontSize: 36,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Find events that help you live more\nsustainably.',
              style: TextStyle(
                fontSize: 15,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 30),
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount =
                    constraints.maxWidth > 700 ? 2 : 1;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: events.length,
                  gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 18,
                    mainAxisSpacing: 18,
                    childAspectRatio: 1.5,
                  ),
                  itemBuilder: (context, index) {
                    bool showButton = false;

                    return StatefulBuilder(
                      builder: (context, setCardState) {
                        return MouseRegion(
                          onEnter: (_) {
                            setCardState(() {
                              showButton = true;
                            });
                          },
                          onExit: (_) {
                            setCardState(() {
                              showButton = false;
                            });
                          },
                          child: GestureDetector(
                            onTap: () {
                              setCardState(() {
                                showButton = true;
                              });
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    events[index],
                                    fit: BoxFit.cover,
                                  ),
                                  AnimatedOpacity(
                                    opacity: showButton ? 1 : 0,
                                    duration: const Duration(
                                      milliseconds: 200,
                                    ),
                                    child: Container(
                                      color: Colors.black.withValues(
                                        alpha: 0.35,
                                      ),
                                      alignment: Alignment.center,
                                      child: ElevatedButton(
                                        onPressed: _openEvents,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF287D35),
                                          foregroundColor: Colors.white,
                                          padding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 22,
                                            vertical: 15,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                        child: const Text(
                                          'Go to Events →',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      );
    }


  Widget _buildFooter() {
    return Container(
      color: green,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      child: const Text(
        '© 2026 EcoLove. Faculty of Computer Science,\nUniversity of Indonesia.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5),
      ),
    );
  }
}

class _Product {
  final String image;

  const _Product(this.image);
}

class _MarketplaceMarquee extends StatefulWidget {
  final List<_Product> products;
  final VoidCallback onTap;

  const _MarketplaceMarquee({
    super.key,
    required this.products,
    required this.onTap,
  });

  @override
  State<_MarketplaceMarquee> createState() => _MarketplaceMarqueeState();
}

class _MarketplaceMarqueeState extends State<_MarketplaceMarquee>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _animationController;
  bool _paused = false;
  static const double _cardWidth = 220;
  static const double _spacing = 20;
  static const double _cardHeight = 280;

  double get _loopDistance =>
      (widget.products.length ~/ 2) * (_cardWidth + _spacing);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 50),
    )..addListener(_updateScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _animationController.repeat();
    });
  }

  void _updateScroll() {
    if (!_scrollController.hasClients || _paused) return;
    final offset = _loopDistance * _animationController.value;
    final max = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(offset.clamp(0.0, max).toDouble());
  }

  void _pause() {
    _paused = true;
    _animationController.stop();
  }

  void _resume() {
    if (!_paused || !_scrollController.hasClients) return;
    _paused = false;
    final progress = (_scrollController.offset / _loopDistance)
        .clamp(0.0, 1.0)
        .toDouble();
    _animationController.forward(from: progress).then((_) {
      if (!mounted || _paused) return;
      _scrollController.jumpTo(0);
      _animationController.repeat();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final columns = widget.products.length ~/ 2;
    return MouseRegion(
      onEnter: (_) => _pause(),
      onExit: (_) => _resume(),
      child: Listener(
        onPointerDown: (_) => _pause(),
        onPointerUp: (_) => _resume(),
        onPointerCancel: (_) => _resume(),
        child: SizedBox(
          height: _cardHeight * 2 + _spacing,
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            itemCount: columns * 2,
            separatorBuilder: (_, __) => const SizedBox(width: _spacing),
            itemBuilder: (context, index) {
              final column = index % columns;
              final firstIndex = column * 2;
              final secondIndex = firstIndex + 1;
              return SizedBox(
                width: _cardWidth,
                child: Column(
                  children: [
                    _MarketplaceCard(
                      image: widget.products[firstIndex].image,
                      onTap: widget.onTap,
                    ),
                    const SizedBox(height: _spacing),
                    _MarketplaceCard(
                      image: widget.products[secondIndex].image,
                      onTap: widget.onTap,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MarketplaceCard extends StatefulWidget {
  final String image;
  final VoidCallback onTap;

  const _MarketplaceCard({required this.image, required this.onTap});

  @override
  State<_MarketplaceCard> createState() => _MarketplaceCardState();
}

class _MarketplaceCardState extends State<_MarketplaceCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: Colors.white,
            child: InkWell(
              onTap: widget.onTap,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(widget.image, fit: BoxFit.cover),
                  AnimatedOpacity(
                    opacity: _hovered ? 1 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: Container(
                      color: Colors.black.withOpacity(0.45),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF287D35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Go to Marketplace →',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
