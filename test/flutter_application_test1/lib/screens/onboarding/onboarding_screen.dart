import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';

/// Онбординг: 4 экрана о том, что делает SpotNote (3-й — квиз «To-Do или список»).
/// Показывается только при первом запуске (флаг в shared_preferences).
/// После «Начать» или «Пропустить» appState.completeOnboarding()
/// переключает MaterialApp на главный экран.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const int _pageCount = 4;

  bool get _isLast => _page == _pageCount - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_isLast) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _finish() {
    HapticFeedback.mediumImpact();
    appState.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <_OnboardingPageData>[
      _OnboardingPageData(
        hero: const _TapHero(),
        title: tr('Приложи телефон —\nсписок уже открыт',
            'Tap your phone —\nthe list is open'),
        body: tr(
            'Наклей NFC-метку на дверь, холодильник или стол. Одно касание открывает нужный список без поиска и лишних кликов.',
            'Stick an NFC tag on a door, fridge or desk. One tap opens the right list — no searching, no extra clicks.'),
      ),
      _OnboardingPageData(
        hero: const _LinkHero(),
        title: tr('Метка хранит\nтолько ссылку', 'The tag stores\njust a link'),
        body: tr(
            'Сами списки лежат файлами на твоём телефоне и работают без интернета. Меняй список сколько угодно — метку перезаписывать не нужно.',
            'Your lists live as files on your phone and work offline. Edit a list as much as you like — no need to rewrite the tag.'),
      ),
      _OnboardingPageData(
        hero: const _TypeQuizHero(),
        title: tr('To-Do или список?', 'To-Do or list?'),
        body: tr(
            'To-Do — дела с галочками: отмечаешь сделанное и видишь «Готово 2 из 5». Список — просто пункты без галочек: что взять, коды, заметки. Тип можно сменить в любой момент.',
            'To-Do — tasks with checkboxes: tick what is done and see “2 of 5 done”. List — plain items without checkboxes: what to take, codes, notes. You can switch the type anytime.'),
      ),
      _OnboardingPageData(
        hero: const _UseCasesHero(),
        title: tr('Чек-листы, заметки\nи Wi-Fi для гостей',
            'Checklists, notes\nand guest Wi-Fi'),
        body: tr(
            'Выход из общаги, продукты, стирка, пароль от Wi-Fi — у каждого места свой список и своя иконка.',
            'Leaving the dorm, groceries, laundry, the Wi-Fi password — every place gets its own list and icon.'),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.kBg,
      body: SafeArea(
        child: Column(
          children: [
            // Шапка: логотип и «Пропустить»
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  kScreenPadding, 8, kScreenPadding, 0),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Image.asset('assets/brand/splash_logo.png',
                        width: 34, height: 34),
                    const SizedBox(width: 8),
                    const Text(
                      'SpotNote',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.kText,
                      ),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _isLast ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: IgnorePointer(
                        ignoring: _isLast,
                        child: PillButton(
                          label: tr('Пропустить', 'Skip'),
                          onPressed: _finish,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _OnboardingPage(data: pages[i]),
              ),
            ),
            // Точки + кнопка
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  kScreenPadding, 0, kScreenPadding, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _pageCount; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _page ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? AppColors.kAccentBright
                                : AppColors.kSurfaceElevated,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SpotButton(
                    label: _isLast
                        ? tr('Начать', 'Get started')
                        : tr('Далее', 'Next'),
                    icon: _isLast ? null : Icons.arrow_forward_rounded,
                    kind: SpotButtonKind.primary,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.hero,
    required this.title,
    required this.body,
  });
  final Widget hero;
  final String title;
  final String body;
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});
  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kScreenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Center(child: data.hero)),
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 32,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
              color: AppColors.kText,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            data.body,
            style: const TextStyle(
              fontSize: 16,
              height: 1.45,
              color: AppColors.kDim,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Иллюстрации (собраны из виджетов, без картинок)
// ─────────────────────────────────────────────────────────────────────────────

/// 1. Касание метки: зелёные круги сигнала вокруг NFC.
class _TapHero extends StatelessWidget {
  const _TapHero();

  @override
  Widget build(BuildContext context) {
    Widget ring(double size, int alpha) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.kSuccess.withAlpha(alpha),
              width: 1.5,
            ),
          ),
        );

    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(250, 40),
          ring(190, 90),
          ring(136, 150),
          IconCircle(
            Icons.nfc_rounded,
            size: 96,
            color: tint(AppColors.kSuccess, 30),
            iconColor: AppColors.kSuccess,
            borderColor: tint(AppColors.kSuccess, 110),
          ),
        ],
      ),
    );
  }
}

/// 2. Метка → ссылка → файл на телефоне.
class _LinkHero extends StatelessWidget {
  const _LinkHero();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconCircle(
              Icons.nfc_rounded,
              size: 72,
              color: tint(AppColors.kSuccess, 30),
              iconColor: AppColors.kSuccess,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: const BoxDecoration(
                        color: AppColors.kDim,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
            const IconCircle(Icons.description_rounded, size: 72),
          ],
        ),
        const SizedBox(height: 26),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.kBorder, width: 1),
          ),
          child: const Text(
            'spotnote://list/a101',
            style: TextStyle(
              fontFamily: kMonoFont,
              fontSize: 15,
              color: AppColors.kText,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr('ссылка на метке  →  файл на телефоне',
              'link on the tag  →  file on your phone'),
          style: const TextStyle(fontSize: 13, color: AppColors.kDim),
        ),
      ],
    );
  }
}

/// 3. Карточки-примеры: To-Do, список, Wi-Fi.
class _UseCasesHero extends StatelessWidget {
  const _UseCasesHero();

  @override
  Widget build(BuildContext context) {
    Widget card(IconData icon, String title, String subtitle, double angle,
        {bool nfc = false}) {
      return Transform.rotate(
        angle: angle,
        child: Container(
          width: 150,
          height: 170,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.kCard,
            borderRadius: BorderRadius.circular(kRadius),
            border: Border.all(color: AppColors.kBorder, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconCircle(icon, size: 48),
                  const Spacer(),
                  if (nfc)
                    const Icon(Icons.nfc_rounded,
                        size: 18, color: AppColors.kSuccess),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.kText,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: AppColors.kDim),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: 320,
      height: 250,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            top: 40,
            child: card(Icons.shopping_basket_rounded,
                tr('Продукты', 'Groceries'), tr('8 пунктов', '8 items'), -0.10),
          ),
          Positioned(
            right: 0,
            top: 40,
            child: card(Icons.router_rounded, tr('Wi-Fi дома', 'Home Wi-Fi'),
                'MyHome_5G', 0.10,
                nfc: true),
          ),
          Positioned(
            top: 0,
            child: card(Icons.door_front_door_rounded,
                tr('Выход из общаги', 'Leaving the dorm'),
                tr('Готово 2 из 3', '2 of 3 done'), 0,
                nfc: true),
          ),
        ],
      ),
    );
  }
}

/// 3. Мини-квиз: пользователь сам решает, To-Do это или список.
class _TypeQuizHero extends StatefulWidget {
  const _TypeQuizHero();

  @override
  State<_TypeQuizHero> createState() => _TypeQuizHeroState();
}

class _TypeQuizHeroState extends State<_TypeQuizHero> {
  int _q = 0;
  bool? _answeredTodo; // что выбрал пользователь в текущем вопросе

  List<(String, bool, String)> get _questions => [
        (
          tr('Позвонить бабушке, оплатить интернет, сдать лабу',
              'Call grandma, pay for internet, hand in the lab'),
          true,
          tr('Это дела — их выполняют и отмечают галочкой.',
              'These are tasks — you do them and tick them off.'),
        ),
        (
          tr('Код домофона 47К, пароль гостевого Wi-Fi',
              'Door code 47K, guest Wi-Fi password'),
          false,
          tr('Это просто информация — отмечать нечего.',
              'This is just info — nothing to tick off.'),
        ),
        (
          tr('Перед выходом: ключи, зарядка, пропуск',
              'Before leaving: keys, charger, pass'),
          true,
          tr('Проверяешь по одному и ставишь галочки.',
              'You check them one by one.'),
        ),
      ];

  void _answer(bool todo) {
    if (_answeredTodo != null) return;
    final correct = todo == _questions[_q].$2;
    HapticFeedback.selectionClick();
    setState(() => _answeredTodo = todo);
    if (correct) HapticFeedback.lightImpact();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() {
        _q = (_q + 1) % _questions.length;
        _answeredTodo = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final (text, isTodo, why) = _questions[_q];
    final answered = _answeredTodo != null;
    final correct = answered && _answeredTodo == isTodo;

    Widget option(bool todo) {
      final selected = _answeredTodo == todo;
      final isRight = todo == isTodo;
      Color border = AppColors.kBorder;
      Color bg = AppColors.kCard;
      if (answered && isRight) {
        border = AppColors.kSuccess;
        bg = tint(AppColors.kSuccess, 30);
      } else if (selected) {
        border = AppColors.kDanger;
        bg = tint(AppColors.kDanger, 26);
      }
      return Expanded(
        child: GestureDetector(
          onTap: () => _answer(todo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 56,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  todo
                      ? Icons.check_box_rounded
                      : Icons.format_list_bulleted_rounded,
                  size: 20,
                  color: AppColors.kText,
                ),
                const SizedBox(width: 8),
                Text(
                  todo ? 'To-Do' : tr('Список', 'List'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.kText,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              tr('Проверь себя · ${_q + 1}/${_questions.length}',
                  'Quick check · ${_q + 1}/${_questions.length}'),
              style: const TextStyle(
                fontSize: 12,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
                color: AppColors.kDim,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Container(
            key: ValueKey(_q),
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.kCard,
              borderRadius: BorderRadius.circular(kRadius),
              border: Border.all(color: AppColors.kBorder, width: 1),
            ),
            child: Text(
              '«$text»',
              style: const TextStyle(
                fontSize: 18,
                height: 1.3,
                fontWeight: FontWeight.w600,
                color: AppColors.kText,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            option(true),
            const SizedBox(width: 10),
            option(false),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: AnimatedOpacity(
            opacity: answered ? 1 : 0,
            duration: const Duration(milliseconds: 160),
            child: Text(
              answered
                  ? '${correct ? tr('Верно! ', 'Right! ') : tr('Не совсем. ', 'Not quite. ')}$why'
                  : '',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: correct ? AppColors.kSuccess : AppColors.kDim,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
