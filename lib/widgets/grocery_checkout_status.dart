import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/controllers/payment_controller.dart';

class GroceryCheckoutStatus extends StatefulWidget {
  const GroceryCheckoutStatus({super.key, this.recheckExpired = false});

  final bool recheckExpired;

  @override
  State<GroceryCheckoutStatus> createState() => _GroceryCheckoutStatusState();
}

class _GroceryCheckoutStatusState extends State<GroceryCheckoutStatus> {
  final controller = PaymentController.instance;
  bool restored = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await controller.restoreCheckout(
        dismissClosedCheckout: widget.recheckExpired,
      );
      if (!mounted) return;
      final expiry = controller.paymentExpiresAt.value;
      if (widget.recheckExpired &&
          controller.checkoutStatus.value == 'PENDING' &&
          expiry != null &&
          !expiry.isAfter(DateTime.now())) {
        await controller.recheckCheckout(dismissClosedCheckout: true);
      }
      if (mounted) setState(() => restored = true);
    });
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final status = controller.checkoutStatus.value;
    if (!restored || status.isEmpty) return const SizedBox.shrink();
    final reference = controller.cashfreeReference.value;
    final expiry = controller.paymentExpiresAt.value;
    final message = controller.statusMessage.value;
    final checkoutError = controller.checkoutLaunchError.value;
    final isLoading = controller.isLoading.value;
    final canRecheck = controller.hasCheckout;

    final (title, description, icon, accent) = switch (status) {
      'EXPIRED' => (
        'Checkout expired',
        'You can start a new payment.',
        Icons.event_busy_rounded,
        const Color(0xFF46566C),
      ),
      'FAILED' => (
        'Checkout closed',
        'Payment failed.',
        Icons.event_busy_rounded,
        const Color(0xFF46566C),
      ),
      'REFUND_PENDING' => (
        'Refund in progress',
        'Check here for updates on your refund.',
        Icons.account_balance_wallet_outlined,
        const Color(0xFF54418C),
      ),
      'REFUNDED' => (
        'Refund complete',
        'Your payment has been refunded.',
        Icons.check_circle_outline_rounded,
        const Color(0xFF146344),
      ),
      'REFUND_FAILED' => (
        'Refund needs attention',
        'Contact support with your Cashfree reference.',
        Icons.support_agent_rounded,
        const Color(0xFF963D40),
      ),
      _ => (
        checkoutError.isEmpty
            ? 'Check your payment'
            : 'Cashfree checkout interrupted',
        checkoutError.isEmpty ? null : checkoutError,
        Icons.hourglass_top_rounded,
        const Color(0xFF146344),
      ),
    };

    final theme = Theme.of(context);
    final tint = Color.alphaBlend(accent.withValues(alpha: .08), Colors.white);
    final border = accent.withValues(alpha: .18);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shadowColor: accent.withValues(alpha: .22),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color.lerp(accent, const Color(0xFF111827), .48)!,
                  accent,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: status == 'PENDING'
                      ? const _PendingHourglass()
                      : Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (description != null)
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF394553),
                    ),
                  ),
                if (status == 'PENDING' && expiry != null) ...[
                  _CheckoutCountdown(expiry: expiry, accent: accent),
                ],
                if (status.startsWith('REFUND_') || status == 'REFUNDED') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      'Cashfree reference: $reference',
                      style: theme.textTheme.bodySmall?.copyWith(color: accent),
                    ),
                  ),
                ],
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF394553),
                    ),
                  ),
                ],
                if (controller.canResumeCheckout) ...[
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: isLoading ? null : controller.resumeCheckout,
                    child: const Text('Resume payment'),
                  ),
                ],
                if (canRecheck) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isLoading ? null : controller.recheckCheckout,
                    icon: isLoading
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 20),
                    label: Text(
                      isLoading ? 'Checking payment…' : 'Check payment status',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  });
}

class _PendingHourglass extends StatefulWidget {
  const _PendingHourglass();

  @override
  State<_PendingHourglass> createState() => _PendingHourglassState();
}

class _PendingHourglassState extends State<_PendingHourglass>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  late final Animation<double> _turns = _controller.drive(
    CurveTween(curve: const Interval(0.75, 1, curve: Curves.easeInOut)),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.reset();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _turns,
    child: const Icon(
      Icons.hourglass_top_rounded,
      color: Colors.white,
      size: 24,
    ),
  );
}

class _CheckoutCountdown extends StatefulWidget {
  const _CheckoutCountdown({required this.expiry, required this.accent});

  final DateTime expiry;
  final Color accent;

  @override
  State<_CheckoutCountdown> createState() => _CheckoutCountdownState();
}

class _CheckoutCountdownState extends State<_CheckoutCountdown> {
  final _ticks = Stream<void>.periodic(const Duration(seconds: 1));

  @override
  Widget build(BuildContext context) => StreamBuilder<void>(
    stream: _ticks,
    builder: (context, _) {
      final remaining = widget.expiry.difference(DateTime.now());
      final seconds = (remaining.inMilliseconds / 1000).ceil();
      if (seconds <= 0) {
        return Center(
          child: Text(
            'Checkout window ended',
            style: TextStyle(color: widget.accent),
          ),
        );
      }
      final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
      final remainder = (seconds % 60).toString().padLeft(2, '0');
      return Center(
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: widget.accent, width: 2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$minutes:$remainder',
              semanticsLabel: '$minutes minutes, $remainder seconds',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: widget.accent,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      );
    },
  );
}
