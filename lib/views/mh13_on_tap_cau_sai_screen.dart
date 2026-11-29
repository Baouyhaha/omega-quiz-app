// MH-13 — Ôn tập câu sai
// Luồng: L3 (Ôn tập câu sai) — vào từ MH-12 Lịch sử / MH-03 Hồ sơ.
// Vào từ: MH-12 (nút "Ôn tập câu sai") hoặc MH-03.
// Đi tiếp: không sang màn khác; hết câu ở chế độ Ôn thì hiện tổng kết trong màn.
// Dữ liệu giả: không có — danh sách lấy từ GET reviews/wrong.
// Chức năng thật: T24 (Học = xem lại kèm đáp án, Ôn = làm lại trắc nghiệm).
// Gỡ câu sai: DELETE reviews/wrong/{questionId} — gọi khi bấm "Đã nhớ" hoặc trả lời đúng ở chế độ Ôn.
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/study.dart';
import '../services/study_service.dart';

class Mh13OnTapCauSaiScreen extends StatefulWidget {
  final String token;

  const Mh13OnTapCauSaiScreen({super.key, required this.token});

  @override
  State<Mh13OnTapCauSaiScreen> createState() =>
      _Mh13OnTapCauSaiScreenState();
}

class _Mh13OnTapCauSaiScreenState extends State<Mh13OnTapCauSaiScreen> {
  late final StudyService _service;
  List<StudyQuestion> _questions = [];
  bool _loading = true;
  String? _error;
  bool _reviewing = false;
  int _reviewIndex = 0;
  bool _flashFlipped = false;
  bool _quizMode = false;
  int? _pickedOption;
  int _quizTotal = 0;
  int _quizCorrect = 0;
  bool _quizFinished = false;

  @override
  void initState() {
    super.initState();
    _service = StudyService(widget.token);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.getWrongQuestions();
      if (!mounted) return;
      setState(() {
        _questions = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _optionText(StudyQuestion q, int? index) {
    if (index == null) return '';
    if (index < 0 || index >= q.options.length) return '';
    return '${'ABCD'[index]}. ${q.options[index]}';
  }

  Widget _wrongCard(StudyQuestion q, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Câu ${index + 1}: ${q.content}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: kTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          if (q.selectedOption != null)
            Text(
              'Bạn chọn: ${_optionText(q, q.selectedOption)}',
              style: const TextStyle(
                fontSize: 14,
                color: kError,
              ),
            ),
          if (q.selectedOption != null) const SizedBox(height: 4),
          if (q.correctOption != null)
            Text(
              'Đáp án đúng: ${_optionText(q, q.correctOption)}',
              style: const TextStyle(
                fontSize: 14,
                color: kSuccess,
              ),
            ),
        ],
      ),
    );
  }

  Widget _listView() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kPrimary));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: kError)),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _load,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }
    if (_questions.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có câu nào sai',
          style: TextStyle(color: kTextSecondary),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        ..._questions.asMap().entries.map((e) => _wrongCard(e.value, e.key)),
        const SizedBox(height: 4),
        SizedBox(
          height: 52,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              setState(() {
                _reviewing = true;
                _reviewIndex = 0;
                _flashFlipped = false;
                _pickedOption = null;
                _quizTotal = _questions.length;
                _quizCorrect = 0;
                _quizFinished = false;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
              foregroundColor: kSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Ôn tập ngay',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Chế độ ôn tập: không tính giờ, hiện đáp án ngay sau mỗi câu.',
          style: TextStyle(
            fontSize: 13,
            color: kTextSecondary,
          ),
        ),
      ],
    );
  }

  bool _busy = false;

  Future<bool> _removeWrong(String questionId) async {
    try {
      await _service.removeWrongQuestion(questionId);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không gỡ được câu sai, thử lại sau.')),
        );
      }
      return false;
    }
  }

  Future<void> _nextCard(bool remembered) async {
    if (_busy) return;
    if (remembered) {
      final q = _questions[_reviewIndex];
      _busy = true;
      final ok = await _removeWrong(q.id);
      _busy = false;
      if (!mounted || !ok) return;
      setState(() {
        _questions.removeAt(_reviewIndex);
        if (_reviewIndex >= _questions.length && _reviewIndex > 0) {
          _reviewIndex--;
        }
        if (_questions.isEmpty) {
          _reviewing = false;
        }
        _flashFlipped = false;
      });
    } else {
      setState(() {
        if (_reviewIndex < _questions.length - 1) {
          _reviewIndex++;
        } else {
          _reviewing = false;
        }
        _flashFlipped = false;
      });
    }
  }

  Future<void> _nextQuizCard() async {
    if (_busy) return;
    final q = _questions[_reviewIndex];
    final isLast = _reviewIndex == _questions.length - 1;
    final wasCorrect = _pickedOption == q.correctOption;
    var removed = false;
    if (wasCorrect) {
      _busy = true;
      removed = await _removeWrong(q.id);
      _busy = false;
      if (!mounted) return;
    }
    setState(() {
      if (wasCorrect) {
        _quizCorrect++;
        if (removed) {
          _questions.removeAt(_reviewIndex);
          if (_reviewIndex >= _questions.length && _reviewIndex > 0) {
            _reviewIndex--;
          }
        } else if (!isLast) {
          _reviewIndex++;
        }
      } else if (!isLast) {
        _reviewIndex++;
      }
      if (isLast) {
        _quizFinished = true;
      }
      _pickedOption = null;
    });
  }

  Widget _modeButton(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? kPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? kSurface : kTextPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          _modeButton('Flashcard', !_quizMode, () {
            setState(() {
              _quizMode = false;
              _pickedOption = null;
              _flashFlipped = false;
              _quizFinished = false;
            });
          }),
          _modeButton('Trắc nghiệm', _quizMode, () {
            setState(() {
              _quizMode = true;
              _pickedOption = null;
              _flashFlipped = false;
              _quizFinished = false;
            });
          }),
        ],
      ),
    );
  }

  Widget _flashcardBody(StudyQuestion q) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _flashFlipped = !_flashFlipped;
            });
          },
          child: Card(
            color: kSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    q.content,
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 16),
                  if (_flashFlipped) ...[
                    for (var i = 0; i < q.options.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '${'ABCD'[i]}. ${q.options[i]}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: i == q.correctOption ||
                                    i == q.selectedOption
                                ? FontWeight.w700
                                : FontWeight.normal,
                            color: i == q.correctOption
                                ? kSuccess
                                : i == q.selectedOption
                                    ? kError
                                    : kTextPrimary,
                          ),
                        ),
                      ),
                    if (q.explanation != null) ...[
                      const SizedBox(height: 4),
                      Text('Giải thích: ${q.explanation!}'),
                    ],
                  ] else
                    const Text('Chạm vào thẻ để xem đáp án'),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_flashFlipped)
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => _nextCard(false),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Chưa nhớ'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => _nextCard(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary,
                      foregroundColor: kSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Đã nhớ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _quizOption(StudyQuestion q, int i) {
    final answered = _pickedOption != null;
    final isCorrect = i == q.correctOption;
    final isPicked = i == _pickedOption;
    Color border = kBorder;
    Color bg = kSurface;
    Color text = kTextPrimary;
    FontWeight weight = FontWeight.normal;
    if (answered) {
      if (isCorrect) {
        border = kSuccess;
        bg = kSuccessTint;
        text = kSuccess;
        weight = FontWeight.w700;
      } else if (isPicked) {
        border = kError;
        bg = kError.withValues(alpha: 0.08);
        text = kError;
        weight = FontWeight.w700;
      }
    }
    return GestureDetector(
      onTap: answered
          ? null
          : () {
              setState(() {
                _pickedOption = i;
              });
            },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Text(
          '${'ABCD'[i]}. ${q.options[i]}',
          style: TextStyle(fontSize: 15, fontWeight: weight, color: text),
        ),
      ),
    );
  }

  Widget _quizBody(StudyQuestion q) {
    final answered = _pickedOption != null;
    final isLast = _reviewIndex == _questions.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q.content,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: kTextPrimary,
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < q.options.length; i++) ...[
          _quizOption(q, i),
          const SizedBox(height: 8),
        ],
        if (answered && q.explanation != null) ...[
          const SizedBox(height: 8),
          Text(
            'Giải thích: ${q.explanation!}',
            style: const TextStyle(
              fontSize: 14,
              color: kTextPrimary,
            ),
          ),
        ],
        if (answered) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _nextQuizCard,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: kSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isLast ? 'Xem kết quả' : 'Câu tiếp',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _quizSummary() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Kết quả ôn tập',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: kTextPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '$_quizCorrect/$_quizTotal câu đúng',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: kPrimary,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _reviewing = false;
                    _quizFinished = false;
                    _pickedOption = null;
                    _flashFlipped = false;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: kSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Quay lại',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reviewView() {
    if (_quizMode && _quizFinished) {
      return _quizSummary();
    }
    if (_questions.isEmpty) {
      return const Center(child: Text('Chưa có câu nào sai'));
    }
    if (_reviewIndex >= _questions.length) {
      _reviewIndex = _questions.length - 1;
    }
    final q = _questions[_reviewIndex];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            TextButton(
              onPressed: () {
                setState(() {
                  _reviewing = false;
                  _flashFlipped = false;
                  _pickedOption = null;
                  _quizFinished = false;
                });
              },
              child: const Text('‹ Danh sách câu sai'),
            ),
            const Spacer(),
            Text(
              'Câu ${_reviewIndex + 1}/${_questions.length}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _modeToggle(),
        const SizedBox(height: 12),
        if (_quizMode) _quizBody(q) else _flashcardBody(q),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 32),
          color: kTextPrimary,
          onPressed: () {
            if (_reviewing) {
              setState(() {
                _reviewing = false;
                _flashFlipped = false;
                _pickedOption = null;
                _quizFinished = false;
              });
            } else {
              Navigator.maybePop(context);
            }
          },
        ),
        title: const Text(
          'Ôn tập câu sai',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: kTextPrimary,
          ),
        ),
      ),
      body: _reviewing ? _reviewView() : _listView(),
    );
  }
}
