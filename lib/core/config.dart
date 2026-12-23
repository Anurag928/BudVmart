/// Keys are injected at build time so no secret is ever committed:
///   flutter run --dart-define=RAZORPAY_KEY=rzp_test_xxx \
///               --dart-define=CLOUDINARY_CLOUD=mycloud \
///               --dart-define=CLOUDINARY_PRESET=budvmart_unsigned
/// Firebase uses google-services.json (see README).
class Config {
  static const razorpayKey = String.fromEnvironment('RAZORPAY_KEY');
  static const cloudinaryCloud = String.fromEnvironment('CLOUDINARY_CLOUD');
  static const cloudinaryPreset = String.fromEnvironment('CLOUDINARY_PRESET');
  /// Address of the free push relay (push-worker/worker.js), e.g. https://budvmart-push.yourname.workers.dev
  static const pushUrl = String.fromEnvironment('PUSH_URL');

  static bool get pushReady => pushUrl.isNotEmpty;
  // Online payment needs the Razorpay Key ID and the worker that holds the Key Secret and verifies payments.
  static bool get razorpayReady => razorpayKey.isNotEmpty && pushUrl.isNotEmpty;
  static bool get cloudinaryReady => cloudinaryCloud.isNotEmpty && cloudinaryPreset.isNotEmpty;

  // Demo-mode credentials (used only until Firebase is configured)
  static const demoOwnerEmail = 'owner@budvmart.in';
  static const demoOwnerPassword = 'owner123';
  static const demoOtp = '123456';
}
