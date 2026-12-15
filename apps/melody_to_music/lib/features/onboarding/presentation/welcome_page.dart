import 'dart:async';

import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../../settings/application/settings_cubit.dart';

/// One page of the welcome tour.
final class WelcomeStep {
  const WelcomeStep(this.icon, this.title, this.text);

  final IconData icon;
  final String title;
  final String text;
}

/// First-run tour: what Learn, Playground and Progress are for, then a
/// suggestion to start lesson 1. Shown once; Settings can show it again.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  static const steps = [
    WelcomeStep(
      Icons.music_note,
      'Welcome to Melody to Music',
      'You can sing a tune. This app helps you understand it, then build '
          'your own melodies and harmonies, one small step at a time. No '
          'experience needed.',
    ),
    WelcomeStep(
      Icons.school,
      'Learn',
      'Short lessons, each in four steps: learn an idea, experiment with '
          'it, practise it, then use it in a melody of your own. Mistakes '
          'are explained, never punished.',
    ),
    WelcomeStep(
      Icons.piano,
      'Playground',
      'Free tools to explore: a keyboard, intervals, scales, chords and '
          'chord progressions in any key. Tap, listen, try things out.',
    ),
    WelcomeStep(
      Icons.insights,
      'Progress',
      'See which lessons you have finished and how your practice is going. '
          'Everything stays on this device.',
    ),
  ];

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool startLesson}) async {
    final router = GoRouter.of(context);
    await context.read<SettingsCubit>().setOnboardingDone();
    router.go(
      startLesson
          ? AppRoutes.lesson(Curriculum.lessons.first.id)
          : AppRoutes.learn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final last = _page == WelcomePage.steps.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => unawaited(_finish(startLesson: false)),
                child: const Text('Skip'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final step in WelcomePage.steps)
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(step.icon, size: 72, color: scheme.primary),
                          const SizedBox(height: 24),
                          Text(
                            step.title,
                            style: text.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            step.text,
                            style: text.bodyLarge,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Semantics(
              label: 'Page ${_page + 1} of ${WelcomePage.steps.length}',
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < WelcomePage.steps.length; i++)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _page
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (last)
                    OutlinedButton(
                      onPressed: () => unawaited(_finish(startLesson: false)),
                      child: const Text('See all lessons'),
                    ),
                  FilledButton(
                    onPressed: last
                        ? () => unawaited(_finish(startLesson: true))
                        : () => unawaited(
                            _controller.nextPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            ),
                          ),
                    child: Text(last ? 'Start lesson 1' : 'Next'),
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
