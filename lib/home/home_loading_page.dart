import 'package:flutter/material.dart';
import '../core/api/page_transition.dart';
import '../overview/overview_service.dart';
import 'home_page.dart';

class _RequestItem {
  final String key;
  final String label;
  HomeRequestStatus status = HomeRequestStatus.loading;

  _RequestItem({
    required this.key,
    required this.label,
  });
}

class HomeLoadingPage extends StatefulWidget {
  final String studentCode;

  const HomeLoadingPage({super.key, required this.studentCode});

  @override
  State<HomeLoadingPage> createState() => _HomeLoadingPageState();
}

class _HomeLoadingPageState extends State<HomeLoadingPage> {
  final OverviewService _overviewService = OverviewService();
  bool _hasNavigated = false;

  final List<_RequestItem> _requests = [
    _RequestItem(key: 'grades', label: 'Voti'),
    _RequestItem(key: 'absences', label: 'Assenze'),
    _RequestItem(key: 'notes', label: 'Note'),
    _RequestItem(key: 'agenda', label: 'Agenda'),
    _RequestItem(key: 'lessons', label: 'Lezioni'),
    _RequestItem(key: 'card', label: 'Studente'),
  ];

  @override
  void initState() {
    super.initState();
    _startLoading();
  }

  void _startLoading() {
    _overviewService.fetchOverviewWithProgress(
      onProgress: (key, status) {
        if (!mounted) return;
        setState(() {
          for (final item in _requests) {
            if (item.key == key) {
              item.status = status;
              break;
            }
          }
        });
        if (_requests.every((r) => r.status != HomeRequestStatus.loading)) {
          _goToHome();
        }
      },
    ).then((_) {
      // Safety fallback in case cached data resolved without all callbacks
      _goToHome();
    });
  }

  void _goToHome() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    Navigator.of(context).pushReplacement(
      CustomPageRoute(child: HomePage(studentCode: widget.studentCode)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? Colors.black : Colors.white;
    final Color fgColor = isDark ? Colors.white : Colors.black;

    final List<List<_RequestItem>> pairs = [];
    for (int i = 0; i < _requests.length; i += 2) {
      pairs.add(
        _requests.sublist(i, i + 2 > _requests.length ? _requests.length : i + 2),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            children: [
              const Spacer(),
              Text(
                'Caricamento dati...',
                style: TextStyle(
                  color: fgColor,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              Column(
                children: pairs.map((pair) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(child: _RequestTile(item: pair[0], fgColor: fgColor)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: pair.length > 1
                              ? _RequestTile(item: pair[1], fgColor: fgColor)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const Spacer(),
              Center(
                child: TextButton(
                  onPressed: _goToHome,
                  style: TextButton.styleFrom(
                    foregroundColor: fgColor.withValues(alpha: 0.75),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                    side: BorderSide(color: fgColor.withValues(alpha: 0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Salta',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final _RequestItem item;
  final Color fgColor;

  const _RequestTile({required this.item, required this.fgColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StatusDot(status: item.status, borderColor: fgColor),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            item.label,
            style: TextStyle(
              color: fgColor,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _StatusDot extends StatelessWidget {
  final HomeRequestStatus status;
  final Color borderColor;

  const _StatusDot({required this.status, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    Color? fillColor;
    Color strokeColor;

    switch (status) {
      case HomeRequestStatus.loading:
        fillColor = Colors.transparent;
        strokeColor = borderColor.withValues(alpha: 0.6);
        break;
      case HomeRequestStatus.success:
        fillColor = Colors.green;
        strokeColor = Colors.green;
        break;
      case HomeRequestStatus.error:
        fillColor = Colors.red;
        strokeColor = Colors.red;
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fillColor,
        border: Border.all(color: strokeColor, width: 2),
      ),
    );
  }
}
