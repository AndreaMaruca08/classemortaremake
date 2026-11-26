import 'package:flutter/material.dart';
import '../core/api/http_client.dart';
import 'grade.dart';
import 'grade_service.dart';
import 'package:classemortaremake/core/extension/theme_extension.dart';

class _SubjectOption {
  final String code;
  final String name;

  const _SubjectOption({required this.code, required this.name});
}

class _HypotheticalEntry {
  double? grade;
  String? subjectCode;

  _HypotheticalEntry({this.subjectCode});
}

class IpotetichePage extends StatefulWidget {
  final List<Grade> voti;
  const IpotetichePage({
    super.key,
    required this.voti,
  });

  @override
  State<IpotetichePage> createState() => _IpotetichePageState();
}

class _IpotetichePageState extends State<IpotetichePage> {
  final List<_HypotheticalEntry> _entries = [];
  late final List<_SubjectOption> _subjects;
  bool _useSubjectMode = false;

  double _initialAverage = 0.0;
  double _hypotheticalAverage = 0.0;

  final List<double> _availableGrades =
      List.generate(21, (index) => index * 0.5);

  @override
  void initState() {
    super.initState();

    final bool settingEnabled = HttpClient().settings.averageBySubject;
    final Map<String, String> subjectMap = {};
    for (final grade in widget.voti) {
      if (_isValidGrade(grade, excludeReligion: settingEnabled)) {
        subjectMap.putIfAbsent(grade.subjectCode, () => grade.subjectFullName);
      }
    }
    _subjects = subjectMap.entries
        .map((e) => _SubjectOption(code: e.key, name: e.value))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    _useSubjectMode = settingEnabled && _subjects.length > 1;

    _initialAverage = _computeAverage(const []);
    _hypotheticalAverage = _initialAverage;
    _addGradeField();
  }

  bool _isValidGrade(Grade grade, {bool? excludeReligion}) {
    if (grade.isCanceled || grade.value == 0.0) return false;
    final bool skipRel = excludeReligion ?? _useSubjectMode;
    if (skipRel &&
        (grade.subjectCode.toUpperCase() == "REL" ||
            grade.subjectFullName.toUpperCase() == "RELIGIONE")) {
      return false;
    }
    return true;
  }

  double _computeAverage(List<_HypotheticalEntry> entries) {
    if (!_useSubjectMode) {
      double sum = 0.0;
      int count = 0;
      for (final grade in widget.voti) {
        if (!grade.isCanceled) {
          sum += grade.value;
          count++;
        }
      }
      for (final entry in entries) {
        if (entry.grade != null) {
          sum += entry.grade!;
          count++;
        }
      }
      return count > 0 ? sum / count : 0.0;
    }

    final Map<String, List<double>> bySubject = {};
    for (final grade in widget.voti) {
      if (_isValidGrade(grade)) {
        bySubject.putIfAbsent(grade.subjectCode, () => []).add(grade.value);
      }
    }
    for (final entry in entries) {
      if (entry.grade != null && entry.subjectCode != null) {
        bySubject.putIfAbsent(entry.subjectCode!, () => []).add(entry.grade!);
      }
    }
    if (bySubject.isEmpty) return 0.0;

    double sumOfAverages = 0.0;
    for (final values in bySubject.values) {
      sumOfAverages += values.reduce((a, b) => a + b) / values.length;
    }
    return sumOfAverages / bySubject.length;
  }

  void _addGradeField() {
    if (_entries.length < 10) {
      setState(() {
        _entries.add(
          _HypotheticalEntry(
            subjectCode: _useSubjectMode && _subjects.isNotEmpty
                ? _subjects.first.code
                : null,
          ),
        );
      });
      _calculateAverage();
    }
  }

  void _removeGradeField() {
    if (_entries.length > 1) {
      setState(() {
        _entries.removeLast();
        _calculateAverage();
      });
    }
  }

  void _calculateAverage() {
    setState(() {
      _hypotheticalAverage = _computeAverage(_entries);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medie Ipotetiche'),
      ),
      body: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    color: context.colorScheme.primary,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Text(
                            'MEDIA IPOTETICA FINALE',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder:
                                (Widget child, Animation<double> animation) {
                              return ScaleTransition(scale: animation, child: child);
                            },
                            child: Text(
                              key: ValueKey<String>(
                                  _hypotheticalAverage.toStringAsFixed(2)),
                              _hypotheticalAverage.toStringAsFixed(2),
                              style: TextStyle(
                                fontSize: 52,
                                fontWeight: FontWeight.bold,
                                color: GradeService.getGradeColor(
                                    _hypotheticalAverage),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Aggiungi i voti che pensi di prendere:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            sliver: SliverList.builder(
              itemCount: _entries.length,
              itemBuilder: (context, index) {
                final entry = _entries[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Column(
                    children: [
                      DropdownButtonFormField<double>(
                        initialValue: entry.grade,
                        hint: Text('Seleziona voto ${index + 1}'),
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.calculate_outlined),
                        ),
                        items: _availableGrades.map((double value) {
                          return DropdownMenuItem<double>(
                            value: value,
                            child: Text(
                              value.toStringAsFixed(1),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: GradeService.getGradeColor(value),
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (double? newValue) {
                          setState(() {
                            entry.grade = newValue;
                          });
                          _calculateAverage();
                        },
                      ),
                      if (_useSubjectMode) ...[
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: entry.subjectCode,
                          hint: const Text('Seleziona materia'),
                          isExpanded: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: const Icon(Icons.book_outlined),
                          ),
                          items: _subjects.map((subject) {
                            return DropdownMenuItem<String>(
                              value: subject.code,
                              child: Text(
                                subject.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newSubjectCode) {
                            setState(() {
                              entry.subjectCode = newSubjectCode;
                            });
                            _calculateAverage();
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            sliver: SliverToBoxAdapter(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  FilledButton.tonal(
                    onPressed: _entries.length > 1 ? _removeGradeField : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red.withValues(alpha: 0.3),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.remove),
                        SizedBox(width: 8),
                        Text('Rimuovi'),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _entries.length < 10 ? _addGradeField : null,
                    child: const Row(
                      children: [
                        Icon(Icons.add),
                        SizedBox(width: 8),
                        Text('Aggiungi'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
