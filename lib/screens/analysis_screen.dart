import 'package:flutter/material.dart';

import '../models/analysis_models.dart';
import '../services/api_service.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, required this.apiService});

  final AnalysisApi apiService;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  static const _sampleText =
      'Elon Musk is the CEO of Tesla in the United States. '
      'Satya Nadella leads Microsoft in Redmond. '
      'Mark Zuckerberg founded Meta in California.';

  final _textController = TextEditingController(text: _sampleText);
  AnalysisResponse? _result;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(() => _errorMessage = 'Please enter text to analyze.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _result = null;
    });

    try {
      final response = await widget.apiService.analyze(text);
      if (!mounted) return;
      setState(() => _result = response);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NER Analysis'),
        backgroundColor: const Color(0xFFFAF8FF),
        surfaceTintColor: const Color(0xFFFAF8FF),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('input-text-field'),
                  controller: _textController,
                  minLines: 6,
                  maxLines: 10,
                  enabled: !_isLoading,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    labelText: 'Text',
                    alignLabelWithHint: true,
                    contentPadding: EdgeInsets.all(14),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: FilledButton(
                    key: const Key('analyze-button'),
                    onPressed: _isLoading ? null : _analyze,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF5667A5),
                      shape: const StadiumBorder(),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Analyze'),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ],
                if (_result != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'People found: ${_result!.relationships.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  if (_result!.relationships.isEmpty)
                    const Text(
                      'No person relationships were found.',
                      style: TextStyle(color: Colors.black54),
                    )
                  else
                    ..._result!.relationships.map(
                      (relationship) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ResultCard(relationship: relationship),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.relationship});

  final RelationshipResult relationship;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FA),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          _ResultRow(
            label: 'Full Name:',
            value: relationship.person,
            bold: true,
          ),
          const SizedBox(height: 10),
          _ResultRow(
            label: 'Organisation:',
            value: relationship.organizations.isEmpty
                ? 'Not detected'
                : relationship.organizations.join(', '),
          ),
          const SizedBox(height: 10),
          _ResultRow(
            label: 'Location:',
            value: relationship.locations.isEmpty
                ? 'Not detected'
                : relationship.locations.join(', '),
          ),
          const SizedBox(height: 10),
          _ResultRow(label: 'Evidence:', value: relationship.evidence),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 125,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
