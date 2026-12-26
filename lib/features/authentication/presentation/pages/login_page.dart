import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/utils/validators.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/caresync_logo.dart';
import 'package:caresync_staff/core/widgets/caresync_scaffold.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Staff login page backed by `POST /api/v1/auth/login` + `GET /api/v1/auth/me`.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
          AuthLoginSubmitted(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CareSyncScaffold(
      showBackButton: false,
      body: SafeArea(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final unauth = state is AuthUnauthenticated ? state : null;
            final isSubmitting = unauth?.isSubmitting ?? false;
            final errorMessage = unauth?.errorMessage;
            final noticeMessage = unauth?.noticeMessage;

            return Center(
              child: SingleChildScrollView(
                padding: AppSpacing.screenPadding,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const CareSyncLogo(size: 48, showWordmark: true),
                      const SizedBox(height: AppSpacing.lg),
                      const AppStatusBadge(
                        label: 'DOCTORS · LAB · PHARMACY · RECEPTION',
                        tone: StatusBadgeTone.champagne,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('Staff Sign In', style: textTheme.displaySmall),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in with your clinic credentials. Your assigned clinical workspace opens automatically.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (noticeMessage != null) ...<Widget>[
                        CareSyncCard(
                          backgroundColor: AppColors.sandSurface,
                          borderColor: const Color(0xFFDFCFAF),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  noticeMessage,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.charcoal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (errorMessage != null) ...<Widget>[
                        CareSyncCard(
                          backgroundColor: AppColors.dangerSurface,
                          borderColor: const Color(0xFFEDC2BC),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.danger,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  errorMessage,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.danger,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      CareSyncCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              CareSyncTextField(
                                label: 'Clinic Email',
                                controller: _emailController,
                                hintText: 'doctor@clinic.in',
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                enabled: !isSubmitting,
                                prefixIcon: const Icon(
                                  Icons.mail_outline_rounded,
                                  size: 18,
                                ),
                                validator: AppValidators.validateEmail,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              CareSyncTextField(
                                label: 'Password',
                                controller: _passwordController,
                                hintText: 'Enter your staff password',
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                enabled: !isSubmitting,
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 18,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  onPressed: () {
                                    setState(
                                      () => _obscurePassword = !_obscurePassword,
                                    );
                                  },
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                  ),
                                ),
                                validator: AppValidators.validatePassword,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              CareSyncButton(
                                label: 'Sign In to CareSync',
                                icon: Icons.login_rounded,
                                isLoading: isSubmitting,
                                onPressed: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.shield_outlined,
                            size: 15,
                            color: AppColors.jade,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Tokens are encrypted on-device. Administrator accounts use the web portal.',
                              style: textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
