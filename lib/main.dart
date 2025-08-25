import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

void main() {
  runApp(const BmiApp());
}

class BmiApp extends StatelessWidget {
  const BmiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BMI Calculator',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C5CE7)),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),
      ),
      home: const BmiHomePage(),
    );
  }
}

enum UnitSystem { metric, imperial }

class BmiHomePage extends StatefulWidget {
  const BmiHomePage({super.key});

  @override
  State<BmiHomePage> createState() => _BmiHomePageState();
}

class _BmiHomePageState extends State<BmiHomePage> {
  final _formKey = GlobalKey<FormState>();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  UnitSystem _units = UnitSystem.metric;

  double? _bmi;
  String? _category;

  @override
  void dispose() {
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  // -----------------------------
  // HELPERS
  // -----------------------------

  double _round(double value, int places) {
    final mod = math.pow(10, places);
    return (value * mod).round() / mod;
  }

  String _categorize(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese ❌🍚🌾❌';
  }

  String get _weightLabel => 'Weight (kg)';
  String get _heightLabel =>
      _units == UnitSystem.metric ? 'Height (cm)' : 'Height (ft\'in")';

  // validate weight (kg)
  String? _validateWeight(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty) return 'Required';
    final n = double.tryParse(v);
    if (n == null) return 'Enter a valid number';
    if (n < 20 || n > 350) return 'Value must be 20 - 350 kg';
    return null;
  }

  // validate height
  String? _validateHeight(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty) return 'Required';

    if (_units == UnitSystem.metric) {
      final n = double.tryParse(v);
      if (n == null) return 'Enter a valid number';
      if (n < 90 || n > 250) return 'Value must be 90 - 250 cm';
      return null;
    } else {
      final totalInches = _parseFeetInches(v);
      if (totalInches == null) return "Enter as 5'2\" or 5 2";
      if (totalInches < 35 || totalInches > 100) {
        return 'Value must be between 2\'11\" and 8\'4\"';
      }
      return null;
    }
  }

  // parse ft'in" into inches
  double? _parseFeetInches(String input) {
    try {
      final normalized = input.replaceAll("\"", "").replaceAll("’", "'").trim();

      if (normalized.contains("'")) {
        final parts = normalized.split("'");
        final feet = int.tryParse(parts[0].trim()) ?? 0;
        final inches =
            parts.length > 1 ? int.tryParse(parts[1].trim()) ?? 0 : 0;
        return feet * 12 + inches.toDouble();
      } else {
        final parts = normalized.split(" ");
        if (parts.length == 2) {
          final feet = int.tryParse(parts[0].trim()) ?? 0;
          final inches = int.tryParse(parts[1].trim()) ?? 0;
          return feet * 12 + inches.toDouble();
        }
        return double.tryParse(normalized); // pure inches
      }
    } catch (_) {
      return null;
    }
  }

  // -----------------------------
  // CALCULATE
  // -----------------------------
  void _calculate() {
    if (!_formKey.currentState!.validate()) return;

    final weight = double.parse(_weightCtrl.text.trim()); // always kg
    double heightMeters;

    if (_units == UnitSystem.metric) {
      final heightCm = double.parse(_heightCtrl.text.trim());
      heightMeters = heightCm / 100.0;
    } else {
      final totalInches = _parseFeetInches(_heightCtrl.text.trim());
      if (totalInches == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid height format")),
        );
        return;
      }
      heightMeters = (totalInches * 2.54) / 100.0; // inches → cm → meters
    }

    final bmi = weight / (heightMeters * heightMeters);

    setState(() {
      _bmi = _round(bmi, 1);
      _category = _categorize(_bmi!);
    });
  }

  void _reset() {
    setState(() {
      _weightCtrl.clear();
      _heightCtrl.clear();
      _bmi = null;
      _category = null;
    });
  }

  // -----------------------------
  // UI
  // -----------------------------
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      resizeToAvoidBottomInset: true, // prevents overflow when keyboard opens
      appBar: AppBar(
        title: const Text('BMI Calculator'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          // ✅ makes the page scrollable
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 0,
                      color: cs.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Enter your details',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 12),
                            SegmentedButton<UnitSystem>(
                              segments: const [
                                ButtonSegment(
                                    value: UnitSystem.metric,
                                    label: Text('Metric')),
                                ButtonSegment(
                                    value: UnitSystem.imperial,
                                    label: Text('Imperial')),
                              ],
                              selected: {_units},
                              onSelectionChanged: (s) {
                                setState(() {
                                  _units = s.first;
                                  _bmi = null;
                                  _category = null;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                            Form(
                              key: _formKey,
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _weightCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    decoration: InputDecoration(
                                      labelText: _weightLabel,
                                      hintText: 'e.g. 70',
                                      prefixIcon:
                                          const Icon(Icons.monitor_weight),
                                    ),
                                    validator: _validateWeight,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _heightCtrl,
                                    keyboardType: TextInputType.text,
                                    decoration: InputDecoration(
                                      labelText: _heightLabel,
                                      hintText: _units == UnitSystem.metric
                                          ? 'e.g. 175'
                                          : 'e.g. 5\'2"',
                                      prefixIcon: const Icon(Icons.height),
                                    ),
                                    validator: _validateHeight,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: _calculate,
                                    icon: const Icon(Icons.calculate),
                                    label: const Text('Calculate'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  tooltip: 'Reset',
                                  onPressed: _reset,
                                  icon: const Icon(Icons.refresh),
                                )
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_bmi != null)
                      _ResultCard(bmi: _bmi!, category: _category!),
                    const SizedBox(height: 8),
                    const _LegendCard(),
                    const SizedBox(height: 16),
                    const _Footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final double bmi;
  final String category;
  const _ResultCard({required this.bmi, required this.category});

  @override
  Widget build(BuildContext context) {
    final color = _resultColor(category, context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your BMI',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  bmi.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    category,
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _resultColor(String category, BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (category.contains("Underweight")) return cs.tertiary;
    if (category.contains("Normal")) return cs.primary;
    if (category.contains("Overweight")) return cs.secondary;
    if (category.contains("Obese")) return Colors.red;
    return cs.primary;
  }
}

class _LegendCard extends StatelessWidget {
  const _LegendCard();

  @override
  Widget build(BuildContext context) {
    final rows = const [
      ['< 18.5', 'Underweight'],
      ['18.5 - 24.9', 'Normal'],
      ['25 - 29.9', 'Overweight'],
      ['≥ 30', 'Obese ❌🍚🌾❌'],
    ];
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('BMI Categories',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...rows.map(
              (r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 100,
                      child: Text(
                        r[0],
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(r[1]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Note: BMI is a screening tool and does not directly assess body fatness or overall health. Consult a professional for personalized advice.',
      textAlign: TextAlign.center,
      style: Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.outline),
    );
  }
}
