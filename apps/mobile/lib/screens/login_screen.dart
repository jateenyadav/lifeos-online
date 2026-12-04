import 'dart:convert';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/look_shapes.dart';
import '../theme/tokens.dart';
import '../widgets/look_fx.dart';
import '../widgets/lumi.dart';
import '../widgets/motion.dart';
import '../auth/auth_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});
  final AuthController controller;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _scrollController = ScrollController();
  bool _showPassword = false;
  bool _registering = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _name.dispose();
    _confirmPassword.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final invalidFields = _form.currentState!.validateGranularly();
    if (invalidFields.isNotEmpty) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !invalidFields.first.mounted) return;
      await Scrollable.ensureVisible(
        invalidFields.first.context,
        duration: const Duration(milliseconds: 250),
        alignment: 0.1,
      );
      return;
    }
    if (_registering) {
      await widget.controller.register(
        _name.text,
        _identifier.text,
        _password.text,
        _confirmPassword.text,
      );
    } else {
      await widget.controller.login(_identifier.text, _password.text);
    }
    if (!mounted) return;
    if (widget.controller.account != null) {
      _password.clear();
      _confirmPassword.clear();
      setState(() => _registering = false);
    }
    await _scrollToStart();
  }

  Future<void> _scrollToStart() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_scrollController.hasClients) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _switchMode() {
    FocusScope.of(context).unfocus();
    widget.controller.clearError();
    _form.currentState?.reset();
    _password.clear();
    _confirmPassword.clear();
    setState(() {
      _registering = !_registering;
      _showPassword = false;
    });
    _scrollToStart();
  }

  /// Copy per look (docs/design/LOOKS.md §4); Classic keeps its words.
  String _t(String classic, {String? beast, String? arcade}) =>
      switch (context.lc.look) {
        Look.beast => beast ?? classic.toUpperCase(),
        Look.arcade => arcade ?? classic.toUpperCase(),
        Look.classic => classic,
      };

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Text(
      context.lc.classic ? text : text.toUpperCase(),
      style: context.lc.classic
          ? TextStyle(
              fontSize: 14,
              color: context.lc.muted,
              fontWeight: FontWeight.w500,
            )
          : Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: context.lc.muted),
    ),
  );

  /// Small print: 12 px in Classic, the look's small body size otherwise.
  TextStyle _small({double? height}) => context.lc.classic
      ? TextStyle(fontSize: 12, color: context.lc.muted, height: height)
      : Theme.of(context).textTheme.bodySmall!.copyWith(height: height);

  Widget _loginForm(AuthController auth) {
    // Usable while the saved session is still being checked.
    final disabled = auth.busy;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_registering) ...[
              _label('Your name'),
              TextFormField(
                controller: _name,
                enabled: !disabled,
                autofillHints: const [AutofillHints.name],
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: 100,
                decoration: const InputDecoration(
                  hintText: 'Enter your name',
                  counterText: '',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your name.'
                    : null,
              ),
              const SizedBox(height: 24),
            ],
            _label(
              _registering
                  ? _t('Email address', beast: 'EMAIL', arcade: 'EMAIL')
                  : _t(
                      'Your ID or email',
                      beast: 'EMAIL OR ID',
                      arcade: 'EMAIL OR ID',
                    ),
            ),
            TextFormField(
              controller: _identifier,
              enabled: !disabled,
              cursorWidth: context.lc.arcade ? 10 : 2,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: [
                _registering ? AutofillHints.email : AutofillHints.username,
              ],
              autocorrect: false,
              maxLength: 254,
              decoration: InputDecoration(
                hintText: _registering
                    ? 'Enter your email'
                    : 'Enter your ID or email',
                counterText: '',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return _registering
                      ? 'Enter your email.'
                      : 'Enter your ID or email.';
                }
                if (_registering &&
                    !RegExp(
                      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                    ).hasMatch(value.trim())) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            _label('Password'),
            TextFormField(
              controller: _password,
              enabled: !disabled,
              cursorWidth: context.lc.arcade ? 10 : 2,
              obscureText: !_showPassword,
              autofillHints: [
                _registering
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: _registering
                  ? TextInputAction.next
                  : TextInputAction.done,
              onFieldSubmitted: (_) {
                if (!_registering) _submit();
              },
              decoration: InputDecoration(
                hintText: 'Enter your password',
                suffixIcon: IconButton(
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                  onPressed: disabled
                      ? null
                      : () => setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: context.lc.muted,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Enter your password.';
                }
                if (utf8.encode(value).length > 72) {
                  return 'Password must be at most 72 bytes.';
                }
                if (_registering && value.length < 8) {
                  return 'Password must be at least 8 characters.';
                }
                return null;
              },
            ),
            if (_registering) ...[
              const SizedBox(height: 24),
              _label('Confirm password'),
              TextFormField(
                controller: _confirmPassword,
                enabled: !disabled,
                obscureText: !_showPassword,
                autofillHints: const [AutofillHints.newPassword],
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  hintText: 'Enter your password again',
                ),
                validator: (value) =>
                    value != _password.text ? 'Passwords do not match.' : null,
              ),
              const SizedBox(height: 10),
              Text(
                'Use at least 8 characters. Maximum 72 bytes.',
                style: _small(),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 12,
                  color: context.lc.muted,
                ),
                SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Your session stays private on this device.',
                    style: _small(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: disabled ? null : _submit,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      auth.busy
                          ? (_registering
                                ? _t(
                                    'Creating your account…',
                                    arcade: 'LOADING…',
                                  )
                                : _t('Signing you in…', arcade: 'LOADING…'))
                          : (_registering
                                ? _t('Create account', arcade: 'NEW GAME')
                                : _t(
                                    'Sign in',
                                    beast: 'LET’S GO',
                                    arcade: 'PRESS START',
                                  )),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 14),
                  if (auth.busy)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.lc.primaryInk,
                      ),
                    )
                  else
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: disabled ? null : _switchMode,
              child: Text(
                _registering
                    ? _t(
                        'Already have an account? Sign in',
                        beast: 'HAVE AN ACCOUNT? GET IN',
                        arcade: 'LOAD SAVED GAME',
                      )
                    : _t(
                        'New here? Create account',
                        beast: 'NEW HERE? JOIN',
                        arcade: 'NEW PLAYER',
                      ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Divider(color: context.lc.border)),
                Flexible(
                  flex: 4,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      _t('or keep it simple', beast: 'OR', arcade: 'OR'),
                      textAlign: TextAlign.center,
                      style: _small(),
                    ),
                  ),
                ),
                Expanded(child: Divider(color: context.lc.border)),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: disabled
                  ? null
                  : () async {
                      FocusScope.of(context).unfocus();
                      await auth.googleLogin();
                      if (!mounted) return;
                      if (auth.account != null) {
                        _password.clear();
                        _confirmPassword.clear();
                        setState(() => _registering = false);
                      }
                      if (auth.account != null || auth.error != null) {
                        await _scrollToStart();
                      }
                    },
              style: context.lc.arcade
                  // Level Up: the cyan pixel button.
                  ? OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      backgroundColor: LifeColors.pixelCyan,
                      foregroundColor: Colors.black,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ).copyWith(
                      shape: WidgetStateProperty.resolveWith(
                        (s) => PixelBorder(
                          pressed: s.contains(WidgetState.pressed),
                        ),
                      ),
                    )
                  : OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      side: BorderSide(
                        color: context.lc.beast
                            ? (context.lc.dark
                                  ? const Color(0xFF333333)
                                  : const Color(0xFF0B0B0B))
                            : context.lc.border,
                        width: context.lc.loudLight ? 1.5 : 1,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          context.lc.classic ? 14 : 4,
                        ),
                      ),
                    ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'G',
                    style: TextStyle(
                      color: context.lc.arcade
                          ? Colors.black
                          : const Color(0xFF4285F4),
                      fontSize: context.lc.arcade ? 12 : 21,
                      fontFamily: context.lc.arcade ? 'PressStart2P' : null,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      _t(
                        'Continue with Google',
                        beast: 'Continue with Google',
                        arcade: 'GOOGLE',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            if (!auth.google.configured) ...[
              const SizedBox(height: 10),
              Text(
                'Google setup is incomplete.\nTap Continue with Google for the next step.',
                textAlign: TextAlign.center,
                style: _small(height: 1.7),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Google creates your account on your first sign-in.',
              textAlign: TextAlign.center,
              style: _small(height: 1.7),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          const Lumi(size: 36),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'LifeOS',
              style: TextStyle(
                fontFamily: headingFont,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: context.lc.text,
                letterSpacing: -0.8,
              ),
            ),
          ),
          if (constraints.maxWidth >= 340 &&
              MediaQuery.textScalerOf(context).scale(10) <= 14) ...[
            const Spacer(),
            const SizedBox(width: 16),
            Flexible(
              child: Text(
                'YOUR PERSONAL SPACE',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1,
                  color: context.lc.muted,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  /// Beast: lime hero with moving stripes. Level Up: pixel lifter and
  /// "PLAYER 1 READY?" (docs/design/LOOKS.md §4).
  Widget _lookHero(BoxConstraints box) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final big = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    if (c.beast) {
      const ink = Color(0xFF0B0B0B);
      return Container(
        decoration: BoxDecoration(
          color: LifeColors.lime,
          borderRadius: BorderRadius.circular(6),
          border: Border.fromBorderSide(c.fillEdge),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            const Positioned(
              right: -16,
              bottom: -16,
              width: 112,
              height: 112,
              child: BeastStripes(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LIFEOS',
                    style: t.labelMedium?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Semantics(
                    header: true,
                    child: Text(
                      'NO ZERO\nDAYS.',
                      textScaler: big,
                      style: t.displaySmall?.copyWith(
                        color: ink,
                        fontSize: box.maxWidth < 360 ? 54 : 64,
                        height: .92,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 210),
                    child: Text(
                      'Your gym, your food, your steps. One app. Now go.',
                      style: t.bodyMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 46),
                ],
              ),
            ),
          ],
        ),
      );
    }
    // Level Up light: a yellow hero, ink heading with the pink shadow.
    final heroInk = c.dark ? null : const Color(0xFF1A1040);
    return Container(
      margin: const EdgeInsets.all(3),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      decoration: BoxDecoration(
        color: c.dark ? const Color(0xFF2E1A6E) : LifeColors.pixelYellow,
        boxShadow: LifeColors.pixelFrame(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PixelLifter(size: 64),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              'PLAYER 1\nREADY?',
              textScaler: big,
              style: t.displaySmall?.copyWith(
                fontSize: box.maxWidth < 360 ? 18 : 22,
                color: heroInk ?? LifeColors.pixelYellow,
                shadows: const [
                  Shadow(color: LifeColors.pixelPink, offset: Offset(3, 3)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Daily quests: lift, eat, walk. Earn XP. Level up your life.',
            style: t.bodyLarge?.copyWith(color: heroInk ?? c.muted),
          ),
        ],
      ),
    );
  }

  Widget _lookBuild(BuildContext context) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: AnimatedBuilder(
            animation: widget.controller,
            builder: (context, _) {
              final auth = widget.controller;
              return LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  controller: _scrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.symmetric(
                    horizontal: box.maxWidth < 400 ? 20 : 32,
                    vertical: 20,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _lookHero(box),
                          const SizedBox(height: 22),
                          Container(
                            margin: c.arcade
                                ? const EdgeInsets.all(3)
                                : EdgeInsets.zero,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            decoration: BoxDecoration(
                              color: !c.dark
                                  ? c.surface
                                  : c.arcade
                                  ? const Color(0xFF1A1040)
                                  : const Color(0xFF0F0F0F),
                              borderRadius: BorderRadius.circular(c.radius),
                              border: c.beast
                                  ? Border.all(
                                      color: c.dark
                                          ? c.border
                                          : const Color(0xFF0B0B0B),
                                      width: c.dark ? 1 : 2,
                                    )
                                  : null,
                              boxShadow: c.arcade
                                  ? LifeColors.pixelFrame(4)
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _registering
                                      ? _t(
                                          'Join',
                                          beast: 'JOIN',
                                          arcade: '> NEW PLAYER',
                                        )
                                      : _t(
                                          'Get in',
                                          beast: 'GET IN',
                                          arcade: '> LOG IN',
                                        ),
                                  style: c.arcade
                                      ? t.headlineMedium?.copyWith(
                                          // Light: an ink heading with
                                          // the pink pixel shadow.
                                          color: c.dark
                                              ? LifeColors.pixelCyan
                                              : c.heading,
                                        )
                                      : t.headlineMedium?.copyWith(
                                          fontSize: 30,
                                        ),
                                ),
                                const SizedBox(height: 20),
                                if (auth.error != null) ...[
                                  Semantics(
                                    liveRegion: true,
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: c.danger.withValues(alpha: .14),
                                        borderRadius: BorderRadius.circular(
                                          c.smallRadius,
                                        ),
                                      ),
                                      child: Text(
                                        auth.error!,
                                        style: t.bodyMedium?.copyWith(
                                          color: c.danger,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],
                                if (auth.wakingServer) ...[
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      'Waking up the server, this can take up to a minute',
                                      style: t.bodyMedium?.copyWith(
                                        color: c.muted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ] else if (!auth.initialized) ...[
                                  Text(
                                    'Checking your session…',
                                    style: t.bodyMedium?.copyWith(
                                      color: c.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                _loginForm(auth),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Web · Android · iOS',
                            textAlign: TextAlign.center,
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!context.lc.classic) return _lookBuild(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Divider(height: 1, color: context.lc.border),
            Expanded(
              child: AnimatedBuilder(
                animation: widget.controller,
                builder: (context, _) {
                  final auth = widget.controller;
                  return LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      controller: _scrollController,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.symmetric(
                        horizontal: constraints.maxWidth < 400 ? 20 : 32,
                        vertical: 28,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Lumi(
                                  size: 64,
                                  mood: auth.busy || !auth.initialized
                                      ? LumiMood.thinking
                                      : LumiMood.happy,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                _registering
                                    ? 'MAKE A LITTLE SPACE FOR YOURSELF'
                                    : 'LET’S PICK UP WHERE YOU LEFT OFF',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.3,
                                  color: context.lc.muted,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _registering
                                    ? 'A fresh start.'
                                    : 'Welcome back.',
                                style: TextStyle(
                                  fontSize: constraints.maxWidth < 400
                                      ? 32
                                      : 36,
                                  fontFamily: headingFont,
                                  fontWeight: FontWeight.w700,
                                  color: context.lc.text,
                                  letterSpacing: -1.2,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _registering
                                    ? 'Create one account for web, Android, and iOS.'
                                    : 'Your space is waiting. Come on in.',
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.6,
                                  color: context.lc.muted,
                                ),
                              ),
                              const SizedBox(height: 24),
                              if (auth.error != null) ...[
                                Semantics(
                                  liveRegion: true,
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: context.lc.danger.withValues(
                                        alpha: .12,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      auth.error!,
                                      style: TextStyle(
                                        color: context.lc.danger,
                                        fontSize: 14,
                                        height: 1.6,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],
                              if (auth.wakingServer) ...[
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    'Waking up the server, this can take up to a minute',
                                    style: TextStyle(
                                      color: context.lc.muted,
                                      fontSize: 14,
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ] else if (!auth.initialized) ...[
                                Text(
                                  'Checking your session…',
                                  style: TextStyle(
                                    color: context.lc.muted,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              _loginForm(auth),
                              const SizedBox(height: 26),
                              Divider(color: context.lc.border),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 13,
                                    color: context.lc.muted,
                                  ),
                                  SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      'A secure start to something good.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.lc.muted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 28),
                              Text(
                                'Web · Android · iOS\nOne connected experience.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: context.lc.muted,
                                  fontSize: 12,
                                  height: 1.9,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
