import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/formatters.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../providers.dart';
import '../widgets/common_widgets.dart';

/// Sign-up form shared by both roles.
class SignupScreen extends ConsumerStatefulWidget {
  /// Creates the signup screen.
  const SignupScreen({super.key, required this.role});

  /// Chosen role.
  final UserRole role;

  /// Route path for this screen.
  static String route({required UserRole role}) => '/signup?role=${role.name}';

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _whatsapp = TextEditingController();
  final TextEditingController _paymentNumber = TextEditingController();
  final TextEditingController _businessName = TextEditingController();
  final TextEditingController _audienceViews = TextEditingController(text: '300');
  final TextEditingController _contacts = TextEditingController(text: '500');
  final TextEditingController _referralCode = TextEditingController();

  String _city = 'Freetown';
  PaymentProvider _provider = PaymentProvider.orangeMoney;
  bool _isSubmitting = false;
  bool _agree = false;

  static const List<String> _cities = <String>[
    'Freetown',
    'Bo',
    'Kenema',
    'Makeni',
    'Koidu',
    'Magburaka',
    'Lungi',
    'Waterloo',
    'Port Loko',
    'Bonthe',
    'Kabala',
    'Other',
  ];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _paymentNumber.dispose();
    _businessName.dispose();
    _audienceViews.dispose();
    _contacts.dispose();
    _referralCode.dispose();
    super.dispose();
  }

  bool get _isPublisher => widget.role == UserRole.publisher;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (!_agree) {
      showSapError(context, const FormatException('Please tick the box to agree to the Sap Moni terms.'));
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await ref.read(appControllerProvider.notifier).signUp(
            name: _name.text,
            phone: _phone.text,
            role: widget.role,
            city: _city,
            paymentProvider: _provider,
            paymentNumber: _paymentNumber.text.isEmpty ? _phone.text : _paymentNumber.text,
            audienceViews: int.tryParse(_audienceViews.text) ?? 0,
            contacts: int.tryParse(_contacts.text) ?? 0,
            businessName: _isPublisher ? '' : _businessName.text,
            whatsappNumber: _whatsapp.text.isEmpty ? _phone.text : _whatsapp.text,
          );
      if (!mounted) {
        return;
      }
      final double bonus = _isPublisher ? kWelcomeBonusLeones : kAdvertiserLaunchCreditLeones;
      showSapSnack(
        context,
        _isPublisher
            ? 'Welcome to Sap Moni! Le ${bonus.toStringAsFixed(0)} welcome bonus added.'
            : 'Welcome! Le ${bonus.toStringAsFixed(0)} launch credit added to your wallet.',
      );
      context.go('/');
    } on FormatException catch (error) {
      if (mounted) {
        showSapError(context, error);
      }
    } catch (error) {
      if (mounted) {
        showSapError(context, error);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isPublisher ? 'Join as Publisher' : 'Join as Advertiser')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            _isPublisher ? 'Start earning from your Status' : 'Grow your business with Sap Moni',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _isPublisher
                ? 'Free forever. We match missions to your audience and city.'
                : 'You get Le ${kAdvertiserLaunchCreditLeones.toStringAsFixed(0)} launch credit to try your first campaign.',
            style: TextStyle(color: Colors.grey.shade600, height: 1.4),
          ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: _isPublisher ? 'Full name' : 'Your name',
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (String? value) =>
                      (value == null || value.trim().length < 2) ? 'Please enter your name' : null,
                ),
                const SizedBox(height: 14),
                if (!_isPublisher) ...<Widget>[
                  TextFormField(
                    controller: _businessName,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Business name',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    validator: (String? value) =>
                        (value == null || value.trim().isEmpty) ? 'Please enter your business name' : null,
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: '076 123 456',
                    prefixIcon: Icon(Icons.phone_android_outlined),
                  ),
                  validator: (String? value) =>
                      (value == null || !SlPhone.isValid(value)) ? 'Enter a valid Sierra Leone number' : null,
                ),
                const SizedBox(height: 14),
                if (_isPublisher) ...<Widget>[
                  TextFormField(
                    controller: _whatsapp,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'WhatsApp number (where you post statuses)',
                      hintText: 'Same as phone if blank',
                      prefixIcon: Icon(Icons.chat_bubble_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _audienceViews,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Typical status views',
                            prefixIcon: Icon(Icons.visibility_outlined),
                          ),
                          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _contacts,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'WhatsApp contacts',
                            prefixIcon: Icon(Icons.people_outline),
                          ),
                          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                DropdownButtonFormField<String>(
                  initialValue: _city,
                  decoration: const InputDecoration(
                    labelText: 'City / Town',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                  items: _cities
                      .map((String city) => DropdownMenuItem<String>(value: city, child: Text(city)))
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() => _city = value);
                    }
                  },
                ),
                const SizedBox(height: 18),
                const Text('How should we pay you?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                SegmentedButton<PaymentProvider>(
                  segments: PaymentProvider.values
                      .map(
                        (PaymentProvider p) => ButtonSegment<PaymentProvider>(
                          value: p,
                          label: Text(p == PaymentProvider.orangeMoney ? 'Orange Money' : 'AfriMoney'),
                          icon: Text(p == PaymentProvider.orangeMoney ? '🟠' : '🔵'),
                        ),
                      )
                      .toList(),
                  selected: <PaymentProvider>{_provider},
                  onSelectionChanged: (Set<PaymentProvider> values) {
                    setState(() => _provider = values.first);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _paymentNumber,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: '${_provider.label} number',
                    hintText: 'Same as phone if blank',
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _referralCode,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Referral code (optional)',
                    prefixIcon: Icon(Icons.card_giftcard_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _agree,
                  onChanged: (bool? value) => setState(() => _agree = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('I agree to the Sap Moni Terms & Privacy Policy.'),
                  subtitle: const Text('Your data stays in Sierra Leone and is never sold.'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4))
                      : Text(_isPublisher ? 'Create free publisher account' : 'Create advertiser account'),
                ),
                const SizedBox(height: 12),
                Text(
                  'By signing up you also join the Sap Moni ambassador program: invite friends and earn commission on their views.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
