/// Tiny translation table for the customer screens. English text is the key, so anything without a
/// translation simply stays in English.
class Lang {
  static String code = 'en';
  static const names = {'en': 'English', 'hi': 'हिन्दी', 'kn': 'ಕನ್ನಡ', 'te': 'తెలుగు'};

  static const _hi = <String, String>{
    'Home': 'होम', 'Categories': 'श्रेणियाँ', 'Orders': 'ऑर्डर', 'Cart': 'कार्ट', 'Profile': 'प्रोफ़ाइल',
    'Shop by category': 'श्रेणी से खरीदें', 'Bestsellers today': 'आज के बेस्टसेलर', 'Your usuals': 'आपकी रोज़ की चीज़ें',
    'Buy again': 'फिर से खरीदें', 'Fresh picks & pantry': 'ताज़ा चुनिंदा और किराना', 'Updated live': 'लाइव अपडेट',
    'Everything fresh': 'सब कुछ ताज़ा', 'Search tomatoes, mangoes, roses…': 'टमाटर, आम, गुलाब खोजें…',
    'Everything picked fresh, sorted for you': 'सब कुछ ताज़ा, आपके लिए छाँटा गया',
    'Add': 'जोड़ें', 'Sold out': 'बिक गया', 'Out of stock': 'स्टॉक में नहीं', 'View cart': 'कार्ट देखें',
    'item': 'आइटम', 'items': 'आइटम', 'My cart': 'मेरा कार्ट', 'Continue shopping': 'खरीदारी जारी रखें',
    'Start shopping': 'खरीदारी शुरू करें', 'Shop now': 'अभी खरीदें', 'Checkout': 'चेकआउट',
    'Deliver to': 'यहाँ पहुँचाएँ', 'Delivery slot': 'डिलीवरी का समय', 'Payment': 'भुगतान',
    'Pay online': 'ऑनलाइन भुगतान', 'Cash on delivery': 'डिलीवरी पर नकद', 'Pay when your order arrives': 'ऑर्डर आने पर भुगतान करें',
    'Order summary': 'ऑर्डर सारांश', 'Subtotal': 'उप-योग', 'You save': 'आपकी बचत', 'Delivery': 'डिलीवरी', 'FREE': 'मुफ़्त',
    'To pay': 'कुल देय', 'Place order': 'ऑर्डर करें', 'Pay': 'भुगतान करें', 'Total': 'कुल',
    'My orders': 'मेरे ऑर्डर', 'Order again': 'फिर से ऑर्डर करें', 'Cancel order': 'ऑर्डर रद्द करें', 'Items': 'सामान',
    'Delivery address': 'डिलीवरी पता', 'Live tracking': 'लाइव ट्रैकिंग', 'Track order': 'ऑर्डर ट्रैक करें',
    'Order placed!': 'ऑर्डर हो गया!', 'Your fresh picks are being prepared.': 'आपका ताज़ा सामान तैयार हो रहा है।',
    'How was your order?': 'आपका ऑर्डर कैसा रहा?', 'Submit rating': 'रेटिंग भेजें', 'Thanks for rating!': 'रेटिंग के लिए धन्यवाद!',
    'Tap to rate this order': 'रेटिंग देने के लिए टैप करें',
    'Recent searches': 'हाल की खोजें', 'Popular right now': 'अभी लोकप्रिय', 'Clear': 'साफ़ करें',
    'You may also like': 'आपको यह भी पसंद आ सकता है', 'CHOOSE QUANTITY': 'मात्रा चुनें', 'Add to cart': 'कार्ट में डालें',
    'Subscribe & get it every morning': 'सब्सक्राइब करें, हर सुबह पाएँ', 'Daily or alternate days · skip anytime': 'रोज़ या एक दिन छोड़कर · कभी भी छोड़ें',
    'Subscribe': 'सब्सक्राइब', 'How often?': 'कितनी बार?', 'Every day': 'हर दिन', 'Every other day': 'एक दिन छोड़कर',
    'Quantity each delivery': 'हर डिलीवरी की मात्रा', 'Start subscription': 'सब्सक्रिप्शन शुरू करें', 'My subscriptions': 'मेरे सब्सक्रिप्शन',
    'Notifications': 'सूचनाएँ', 'Wishlist': 'पसंदीदा', 'Privacy policy': 'गोपनीयता नीति', 'Image credits': 'फ़ोटो श्रेय',
    'Sign out': 'साइन आउट', 'Language': 'भाषा', 'Save address': 'पता सहेजें',
    'Welcome 👋': 'स्वागत है 👋', 'Continue with Google': 'Google से जारी रखें', 'Not a customer?': 'ग्राहक नहीं हैं?',
    'Fresh from the\nmarket to your door': 'बाज़ार से ताज़ा\nसीधे आपके घर', 'Secure sign-in · ': 'सुरक्षित साइन-इन · ',
  };

  static const _kn = <String, String>{
    'Home': 'ಮುಖಪುಟ', 'Categories': 'ವಿಭಾಗಗಳು', 'Orders': 'ಆರ್ಡರ್‌ಗಳು', 'Cart': 'ಕಾರ್ಟ್', 'Profile': 'ಪ್ರೊಫೈಲ್',
    'Shop by category': 'ವಿಭಾಗದಂತೆ ಖರೀದಿಸಿ', 'Bestsellers today': 'ಇಂದಿನ ಹೆಚ್ಚು ಮಾರಾಟ', 'Your usuals': 'ನಿಮ್ಮ ದಿನನಿತ್ಯದವು',
    'Buy again': 'ಮತ್ತೆ ಖರೀದಿಸಿ', 'Fresh picks & pantry': 'ತಾಜಾ ಆಯ್ಕೆ ಮತ್ತು ದಿನಸಿ', 'Updated live': 'ನೇರ ಅಪ್‌ಡೇಟ್',
    'Everything fresh': 'ಎಲ್ಲವೂ ತಾಜಾ', 'Search tomatoes, mangoes, roses…': 'ಟೊಮೆಟೊ, ಮಾವು, ಗುಲಾಬಿ ಹುಡುಕಿ…',
    'Everything picked fresh, sorted for you': 'ಎಲ್ಲವೂ ತಾಜಾ, ನಿಮಗಾಗಿ ವಿಂಗಡಿಸಲಾಗಿದೆ',
    'Add': 'ಸೇರಿಸಿ', 'Sold out': 'ಮಾರಾಟವಾಗಿದೆ', 'Out of stock': 'ಸ್ಟಾಕ್ ಇಲ್ಲ', 'View cart': 'ಕಾರ್ಟ್ ನೋಡಿ',
    'item': 'ವಸ್ತು', 'items': 'ವಸ್ತುಗಳು', 'My cart': 'ನನ್ನ ಕಾರ್ಟ್', 'Continue shopping': 'ಖರೀದಿ ಮುಂದುವರಿಸಿ',
    'Start shopping': 'ಖರೀದಿ ಆರಂಭಿಸಿ', 'Shop now': 'ಈಗ ಖರೀದಿಸಿ', 'Checkout': 'ಚೆಕ್‌ಔಟ್',
    'Deliver to': 'ತಲುಪಿಸುವ ವಿಳಾಸ', 'Delivery slot': 'ಡೆಲಿವರಿ ಸಮಯ', 'Payment': 'ಪಾವತಿ',
    'Pay online': 'ಆನ್‌ಲೈನ್ ಪಾವತಿ', 'Cash on delivery': 'ಡೆಲಿವರಿ ವೇಳೆ ನಗದು', 'Pay when your order arrives': 'ಆರ್ಡರ್ ಬಂದಾಗ ಪಾವತಿಸಿ',
    'Order summary': 'ಆರ್ಡರ್ ಸಾರಾಂಶ', 'Subtotal': 'ಉಪಮೊತ್ತ', 'You save': 'ನಿಮ್ಮ ಉಳಿತಾಯ', 'Delivery': 'ಡೆಲಿವರಿ', 'FREE': 'ಉಚಿತ',
    'To pay': 'ಪಾವತಿಸಬೇಕಾದದ್ದು', 'Place order': 'ಆರ್ಡರ್ ಮಾಡಿ', 'Pay': 'ಪಾವತಿಸಿ', 'Total': 'ಒಟ್ಟು',
    'My orders': 'ನನ್ನ ಆರ್ಡರ್‌ಗಳು', 'Order again': 'ಮತ್ತೆ ಆರ್ಡರ್ ಮಾಡಿ', 'Cancel order': 'ಆರ್ಡರ್ ರದ್ದುಮಾಡಿ', 'Items': 'ವಸ್ತುಗಳು',
    'Delivery address': 'ಡೆಲಿವರಿ ವಿಳಾಸ', 'Live tracking': 'ನೇರ ಟ್ರ್ಯಾಕಿಂಗ್', 'Track order': 'ಆರ್ಡರ್ ಟ್ರ್ಯಾಕ್ ಮಾಡಿ',
    'Order placed!': 'ಆರ್ಡರ್ ಆಯಿತು!', 'Your fresh picks are being prepared.': 'ನಿಮ್ಮ ತಾಜಾ ವಸ್ತುಗಳು ಸಿದ್ಧವಾಗುತ್ತಿವೆ.',
    'How was your order?': 'ನಿಮ್ಮ ಆರ್ಡರ್ ಹೇಗಿತ್ತು?', 'Submit rating': 'ರೇಟಿಂಗ್ ಕಳುಹಿಸಿ', 'Thanks for rating!': 'ರೇಟಿಂಗ್‌ಗೆ ಧನ್ಯವಾದಗಳು!',
    'Tap to rate this order': 'ರೇಟಿಂಗ್ ನೀಡಲು ಟ್ಯಾಪ್ ಮಾಡಿ',
    'Recent searches': 'ಇತ್ತೀಚಿನ ಹುಡುಕಾಟಗಳು', 'Popular right now': 'ಈಗ ಜನಪ್ರಿಯ', 'Clear': 'ತೆರವುಗೊಳಿಸಿ',
    'You may also like': 'ನಿಮಗೆ ಇದೂ ಇಷ್ಟವಾಗಬಹುದು', 'CHOOSE QUANTITY': 'ಪ್ರಮಾಣ ಆಯ್ಕೆಮಾಡಿ', 'Add to cart': 'ಕಾರ್ಟ್‌ಗೆ ಸೇರಿಸಿ',
    'Subscribe & get it every morning': 'ಚಂದಾದಾರರಾಗಿ, ಪ್ರತಿದಿನ ಬೆಳಿಗ್ಗೆ ಪಡೆಯಿರಿ', 'Daily or alternate days · skip anytime': 'ಪ್ರತಿದಿನ ಅಥವಾ ದಿನಬಿಟ್ಟು ದಿನ · ಯಾವಾಗ ಬೇಕಾದರೂ ಬಿಡಿ',
    'Subscribe': 'ಚಂದಾದಾರಿಕೆ', 'How often?': 'ಎಷ್ಟು ಬಾರಿ?', 'Every day': 'ಪ್ರತಿದಿನ', 'Every other day': 'ದಿನಬಿಟ್ಟು ದಿನ',
    'Quantity each delivery': 'ಪ್ರತಿ ಡೆಲಿವರಿಯ ಪ್ರಮಾಣ', 'Start subscription': 'ಚಂದಾದಾರಿಕೆ ಆರಂಭಿಸಿ', 'My subscriptions': 'ನನ್ನ ಚಂದಾದಾರಿಕೆಗಳು',
    'Notifications': 'ಅಧಿಸೂಚನೆಗಳು', 'Wishlist': 'ಇಷ್ಟದ ಪಟ್ಟಿ', 'Privacy policy': 'ಗೌಪ್ಯತಾ ನೀತಿ', 'Image credits': 'ಚಿತ್ರ ಮೂಲಗಳು',
    'Sign out': 'ಸೈನ್ ಔಟ್', 'Language': 'ಭಾಷೆ', 'Save address': 'ವಿಳಾಸ ಉಳಿಸಿ',
    'Welcome 👋': 'ಸ್ವಾಗತ 👋', 'Continue with Google': 'Google ಮೂಲಕ ಮುಂದುವರಿಸಿ', 'Not a customer?': 'ಗ್ರಾಹಕರಲ್ಲವೇ?',
    'Fresh from the\nmarket to your door': 'ಮಾರುಕಟ್ಟೆಯಿಂದ ತಾಜಾ\nನಿಮ್ಮ ಮನೆಬಾಗಿಲಿಗೆ', 'Secure sign-in · ': 'ಸುರಕ್ಷಿತ ಸೈನ್-ಇನ್ · ',
  };

  static const _te = <String, String>{
    'Home': 'హోమ్', 'Categories': 'విభాగాలు', 'Orders': 'ఆర్డర్లు', 'Cart': 'కార్ట్', 'Profile': 'ప్రొఫైల్',
    'Shop by category': 'విభాగం వారీగా కొనండి', 'Bestsellers today': 'ఈరోజు ఎక్కువగా అమ్ముడైనవి', 'Your usuals': 'మీరు ఎప్పుడూ కొనేవి',
    'Buy again': 'మళ్ళీ కొనండి', 'Fresh picks & pantry': 'తాజా ఎంపికలు & కిరాణా', 'Updated live': 'లైవ్ అప్‌డేట్',
    'Everything fresh': 'అన్నీ తాజాగా', 'Search tomatoes, mangoes, roses…': 'టమాటా, మామిడి, గులాబీ వెతకండి…',
    'Everything picked fresh, sorted for you': 'అన్నీ తాజాగా, మీ కోసం అమర్చినవి',
    'Add': 'జోడించండి', 'Sold out': 'అమ్ముడైపోయింది', 'Out of stock': 'స్టాక్ లేదు', 'View cart': 'కార్ట్ చూడండి',
    'item': 'వస్తువు', 'items': 'వస్తువులు', 'My cart': 'నా కార్ట్', 'Continue shopping': 'షాపింగ్ కొనసాగించండి',
    'Start shopping': 'షాపింగ్ ప్రారంభించండి', 'Shop now': 'ఇప్పుడే కొనండి', 'Checkout': 'చెక్‌అవుట్',
    'Deliver to': 'డెలివరీ చిరునామా', 'Delivery slot': 'డెలివరీ సమయం', 'Payment': 'చెల్లింపు',
    'Pay online': 'ఆన్‌లైన్ చెల్లింపు', 'Cash on delivery': 'డెలివరీ సమయంలో నగదు', 'Pay when your order arrives': 'ఆర్డర్ వచ్చినప్పుడు చెల్లించండి',
    'Order summary': 'ఆర్డర్ సారాంశం', 'Subtotal': 'ఉప మొత్తం', 'You save': 'మీ ఆదా', 'Delivery': 'డెలివరీ', 'FREE': 'ఉచితం',
    'To pay': 'చెల్లించాల్సింది', 'Place order': 'ఆర్డర్ చేయండి', 'Pay': 'చెల్లించండి', 'Total': 'మొత్తం',
    'My orders': 'నా ఆర్డర్లు', 'Order again': 'మళ్ళీ ఆర్డర్ చేయండి', 'Cancel order': 'ఆర్డర్ రద్దు చేయండి', 'Items': 'వస్తువులు',
    'Delivery address': 'డెలివరీ చిరునామా', 'Live tracking': 'లైవ్ ట్రాకింగ్', 'Track order': 'ఆర్డర్ ట్రాక్ చేయండి',
    'Order placed!': 'ఆర్డర్ అయింది!', 'Your fresh picks are being prepared.': 'మీ తాజా వస్తువులు సిద్ధమవుతున్నాయి.',
    'How was your order?': 'మీ ఆర్డర్ ఎలా ఉంది?', 'Submit rating': 'రేటింగ్ పంపండి', 'Thanks for rating!': 'రేటింగ్ ఇచ్చినందుకు ధన్యవాదాలు!',
    'Tap to rate this order': 'రేటింగ్ ఇవ్వడానికి నొక్కండి',
    'Recent searches': 'ఇటీవలి శోధనలు', 'Popular right now': 'ఇప్పుడు ప్రాచుర్యంలో', 'Clear': 'తొలగించండి',
    'You may also like': 'మీకు ఇవి కూడా నచ్చవచ్చు', 'CHOOSE QUANTITY': 'పరిమాణం ఎంచుకోండి', 'Add to cart': 'కార్ట్‌కు జోడించండి',
    'Subscribe & get it every morning': 'సబ్‌స్క్రైబ్ చేసి ప్రతి ఉదయం పొందండి', 'Daily or alternate days · skip anytime': 'ప్రతిరోజు లేదా రోజు విడిచి రోజు · ఎప్పుడైనా ఆపండి',
    'Subscribe': 'సబ్‌స్క్రైబ్', 'How often?': 'ఎంత తరచుగా?', 'Every day': 'ప్రతిరోజు', 'Every other day': 'రోజు విడిచి రోజు',
    'Quantity each delivery': 'ప్రతి డెలివరీ పరిమాణం', 'Start subscription': 'సబ్‌స్క్రిప్షన్ ప్రారంభించండి', 'My subscriptions': 'నా సబ్‌స్క్రిప్షన్లు',
    'Notifications': 'నోటిఫికేషన్లు', 'Wishlist': 'ఇష్టమైనవి', 'Privacy policy': 'గోప్యతా విధానం', 'Image credits': 'చిత్రాల మూలాలు',
    'Sign out': 'సైన్ అవుట్', 'Language': 'భాష', 'Save address': 'చిరునామా సేవ్ చేయండి',
    'Welcome 👋': 'స్వాగతం 👋', 'Continue with Google': 'Google తో కొనసాగండి', 'Not a customer?': 'కస్టమర్ కాదా?',
    'Fresh from the\nmarket to your door': 'మార్కెట్ నుండి తాజాగా\nమీ ఇంటి వద్దకు', 'Secure sign-in · ': 'సురక్షిత సైన్-ఇన్ · ',
  };

  static String of(String en) => switch (code) { 'hi' => _hi[en] ?? en, 'kn' => _kn[en] ?? en, 'te' => _te[en] ?? en, _ => en };
}

/// Translate a piece of customer-facing English text into the chosen language.
String tr(String en) => Lang.of(en);
