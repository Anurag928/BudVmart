/// Keys are injected at build time so no secret is ever committed:
///   flutter run --dart-define=RAZORPAY_KEY=rzp_test_xxx \
///               --dart-define=CLOUDINARY_CLOUD=mycloud \
///               --dart-define=CLOUDINARY_PRESET=budvmart_unsigned
/// Firebase uses google-services.json (see README).
class Config {
  static const razorpayKey = String.fromEnvironment('RAZORPAY_KEY');
  static const cloudinaryCloud = String.fromEnvironment('CLOUDINARY_CLOUD');
  static const cloudinaryPreset = String.fromEnvironment('CLOUDINARY_PRESET');

  static bool get razorpayReady => razorpayKey.isNotEmpty;
  static bool get cloudinaryReady => cloudinaryCloud.isNotEmpty && cloudinaryPreset.isNotEmpty;

  // Demo-mode credentials (used only until Firebase is configured)
  static const demoOwnerEmail = 'owner@budvmart.in';
  static const demoOwnerPassword = 'owner123';
  static const demoOtp = '123456';
}
