import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/caresync_logo.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.roleTag,
    required this.title,
    required this.subtitle,
    required this.highlights,
    required this.icon,
    required this.accentColor,
  });

  final String roleTag;
  final String title;
  final String subtitle;
  final List<String> highlights;
  final IconData icon;
  final Color accentColor;
}

/// Executive 3-step Staff Onboarding introducing Doctor, Lab, and Pharmacy workflows.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  static const List<_OnboardingSlide> _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      roleTag: 'DOCTOR CONSOLE',
      title: 'Consult & Write Your Way',
      subtitle:
          'Manage arrived patients, start visits, and create digital parchas using structured text, Hinglish voice dictation, or finger & stylus writing.',
      highlights: <String>[
        'Text, Voice AI & Digital Writing Board',
        'Doctor Review Required Before Routing',
        'Live Queue & Lab Abnormal Alerts',
      ],
      icon: LucideIcons.stethoscope,
      accentColor: AppColors.deepMineral,
    ),
    _OnboardingSlide(
      roleTag: 'PATHOLOGY PORTAL',
      title: 'Fast Diagnostics & PDF Reports',
      subtitle:
          'Track pending collections, record verified test values with reference ranges, flag critical results, and upload official PDF reports securely.',
      highlights: <String>[
        'Sample Collection to Ready Workflow',
        'Abnormal Value Alert Escalation',
        'Verified PDF Report Upload (Up to 10 MB)',
      ],
      icon: LucideIcons.microscope,
      accentColor: AppColors.terracotta,
    ),
    _OnboardingSlide(
      roleTag: 'PHARMACY DESK',
      title: 'Safe Dispensing & GST Bills',
      subtitle:
          'Fulfill incoming prescriptions with live stock checks, accurate inventory updates, and instant GST Bill & Dosage Parcha PDFs.',
      highlights: <String>[
        'Prescription & Walk-in Stock Lookup',
        'Verified Stock Deduction on Dispense',
        'GST Invoice & Dosage Parcha PDF',
      ],
      icon: LucideIcons.pill,
      accentColor: AppColors.forest,
    ),
    _OnboardingSlide(
      roleTag: 'RECEPTION DESK',
      title: 'Appointments, Queue & Billing',
      subtitle:
          'Manage walk-in bookings, gate QR check-ins, live wait times, and consultation or UPI payments directly from the front desk.',
      highlights: <String>[
        'Doctor Slot Availability & Booking',
        'Live Queue & Gate QR Check-In',
        'Cash, Card & Dynamic UPI Billing',
      ],
      icon: LucideIcons.calendarClock,
      accentColor: AppColors.champagne,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _completeOnboarding() {
    context.read<AuthBloc>().add(const AuthOnboardingCompleted());
  }

  Future<void> _nextSlide() async {
    if (_currentIndex >= _slides.length - 1) {
      _completeOnboarding();
      return;
    }
    await _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isLast = _currentIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: CareSyncLogo(size: 36, showWordmark: true),
                  ),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                slide.accentColor,
                                AppColors.deepMineral,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(AppRadii.xl),
                            border: Border.all(
                              color: AppColors.champagne.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  AppStatusBadge(
                                    label: slide.roleTag,
                                    tone: StatusBadgeTone.champagne,
                                  ),
                                  Text(
                                    '0${index + 1} / 0${_slides.length}',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.warmIvory.withValues(
                                        alpha: 0.78,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppColors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(AppRadii.lg),
                                  border: Border.all(
                                    color: AppColors.champagne.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  slide.icon,
                                  size: 32,
                                  color: AppColors.warmIvory,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                slide.title,
                                style: textTheme.displaySmall?.copyWith(
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                slide.subtitle,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.warmIvory.withValues(
                                    alpha: 0.88,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        CareSyncCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'KEY WORKFLOW CAPABILITIES',
                                style: textTheme.labelSmall?.copyWith(
                                  letterSpacing: 0.7,
                                  color: AppColors.forest,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              ...slide.highlights.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: <Widget>[
                                      Container(
                                        width: 24,
                                        height: 24,
                                        decoration: const BoxDecoration(
                                          color: AppColors.sandSurface,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.check_rounded,
                                          size: 14,
                                          color: AppColors.deepMineral,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          item,
                                          style: textTheme.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(_slides.length, (index) {
                      final active = index == _currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.deepMineral
                              : AppColors.champagne.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CareSyncButton(
                    label: isLast ? 'Get Started' : 'Continue',
                    icon: isLast
                        ? Icons.login_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _nextSlide,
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
