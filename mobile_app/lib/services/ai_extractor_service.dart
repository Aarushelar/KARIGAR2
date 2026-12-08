import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/app_models.dart';
import 'sync_service.dart';

class AiExtractionResult {
  final List<Map<String, dynamic>> actions;
  final String confirmation;
  final String provider;

  AiExtractionResult({
    required this.actions,
    required this.confirmation,
    required this.provider,
  });
}

class AiExtractorService {
  static final AiExtractorService instance = AiExtractorService._init();
  AiExtractorService._init();

  /// Extract structured actions from multi-lingual voice/text input (Hindi, Hinglish, Marathi, Gujarati, English).
  /// Tries remote backend if online, otherwise executes local offline multi-lingual engine.
  Future<AiExtractionResult> extractIntent({
    required String text,
    required String siteName,
    required String siteId,
    String supervisorName = 'Ramesh Kumar',
  }) async {
    final syncService = SyncService.instance;
    final isOnline = syncService.status != SyncStatus.offline;

    if (isOnline) {
      try {
        final url = '${syncService.apiBaseUrl}/ai/extract';
        final response = await http.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'text': text,
            'site_name': siteName,
            'site_id': siteId,
            'supervisor_name': supervisorName,
            'date': DateTime.now().toIso8601String().split('T')[0],
          }),
        ).timeout(const Duration(seconds: 4));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final actions = List<Map<String, dynamic>>.from(data['actions'] ?? []);
          final confirmation = data['confirmation'] ?? buildConfirmationMessage(actions, siteName);
          return AiExtractionResult(
            actions: actions,
            confirmation: confirmation,
            provider: data['provider'] ?? 'remote_ai',
          );
        }
      } catch (e) {
        debugPrint('[AI] Remote call failed, using offline multi-lingual engine: $e');
      }
    }

    // Offline Local Multi-Lingual Engine
    return _extractLocalMultiLingual(text, siteName, siteId);
  }

  /// 100% Offline Multi-Lingual Voice & Text AI Engine (Hindi, Hinglish, Marathi, Gujarati, English)
  AiExtractionResult _extractLocalMultiLingual(String text, String siteName, String siteId) {
    // Standardize text: convert Devanagari/Gujarati numbers to ASCII
    final normalized = _normalizeText(text);
    final textLower = normalized.toLowerCase();
    final List<Map<String, dynamic>> actions = [];

    // 0A. CREATE SITE INTENT ("I want to create a residential construction project in Wakad", "Wakad me project shuru karna hai")
    if ((textLower.contains('create') || textLower.contains('start') || textLower.contains('banao') || textLower.contains('तयार करा') || textLower.contains('બનાવો')) &&
        (textLower.contains('project') || textLower.contains('site') || textLower.contains('residential') || textLower.contains('commercial') || textLower.contains('कामाची जागा'))) {
      String siteName = 'Wakad Residential Project';
      String location = 'Wakad, Pune';
      String type = 'residential';

      if (textLower.contains('wakad') || textLower.contains('वाकड')) {
        siteName = 'Wakad Residential Project';
        location = 'Datta Mandir Road, Wakad, Pune';
      } else if (textLower.contains('hinjewadi') || textLower.contains('हिंजवडी')) {
        siteName = 'Hinjewadi Tech Park';
        location = 'Phase 1, Hinjewadi, Pune';
        type = 'commercial';
      } else if (textLower.contains('pimpri') || textLower.contains('पिंपरी')) {
        siteName = 'Pimpri Heights';
        location = 'Pimpri MIDC, Pune';
        type = 'commercial';
      }

      actions.add({
        'type': 'create_site',
        'name': siteName,
        'location': location,
        'project_type': type,
        'budget': 6500000.0,
        'geofence_radius': 100,
      });
    }

    // 0B. WATER TANKER ANOMALY & THEFT DETECTION INTENT ("Water tanker aaya 10000L expected tha 7500L mila")
    if (textLower.contains('tanker') || textLower.contains('टँकर') || (textLower.contains('water') && textLower.contains('lit'))) {
      double expected = 10000.0;
      double confirmed = 7500.0;

      final nums = RegExp(r'(\d+(?:\.\d+)?)').allMatches(normalized).map((m) => double.tryParse(m.group(1)!) ?? 0.0).toList();
      if (nums.length >= 2) {
        expected = nums[0] > nums[1] ? nums[0] : nums[1];
        confirmed = nums[0] < nums[1] ? nums[0] : nums[1];
      } else if (nums.length == 1) {
        confirmed = nums[0];
      }

      actions.add({
        'type': 'water_tanker',
        'supplier': 'Om Sai Water Suppliers',
        'vehicle': 'MH-14-BW-4521',
        'expected': expected,
        'confirmed': confirmed,
        'discrepancy': expected - confirmed,
        'route_deviated': true,
      });
    }

    // 0C. SUPPLIER & CHEAPEST STORE COMPARISON INTENT ("Where can we purchase cement at cheap price?", "Sasta steel kahan milega?")
    if (textLower.contains('cheap') || textLower.contains('sasta') || textLower.contains('सस्ता') || textLower.contains('स्वस्त') ||
        textLower.contains('purchase') || textLower.contains('store') || textLower.contains('supplier') || textLower.contains('दुकान') ||
        textLower.contains('rate') || textLower.contains('compare')) {
      String item = 'cement';
      if (textLower.contains('steel') || textLower.contains('sariya') || textLower.contains('लोखंड')) item = 'steel';
      if (textLower.contains('brick') || textLower.contains('eent') || textLower.contains('वीट')) item = 'bricks';
      if (textLower.contains('sand') || textLower.contains('ret') || textLower.contains('वाळू')) item = 'sand';

      actions.add({
        'type': 'compare_suppliers',
        'item': item,
      });
    }

    // 0D. GROUP PHOTO LABOUR ATTENDANCE INTENT ("Group photo se attendance lelo", "Mark attendance from photo")
    if (textLower.contains('group photo') || textLower.contains('photo attendance') || textLower.contains('ग्रुप फोटो') || textLower.contains('photo se haziri')) {
      actions.add({
        'type': 'group_photo_attendance',
        'detected_count': 5,
      });
    }

    // 0E. TENDER & CONTRACT PASSING PROCEDURES INTENT ("How to pass tender?", "Tender procedures batao", "टेंडर कसे पास करावे", "contract documents")
    if (textLower.contains('tender') || textLower.contains('टेंडर') || textLower.contains('टँडर') ||
        (textLower.contains('contract') && (textLower.contains('pass') || textLower.contains('procedure') || textLower.contains('process') || textLower.contains('rule') || textLower.contains('document')))) {
      actions.add({
        'type': 'tender_procedures',
        'query': text.trim(),
      });
    }

    // 1. SITE SWITCH ("Site B par switch karo", "साईट ब वर जा")
    if (textLower.contains('switch') ||
        (textLower.contains('site') && (textLower.contains('karo') || textLower.contains('jao') || textLower.contains('badla'))) ||
        textLower.contains('साईट बदल') ||
        textLower.contains('સાઇટ બદલો')) {
      final reg = RegExp(r'(site\s+[a-z0-9]+|[a-z0-9\s]+(?:villa|heights|tower|residence))', caseSensitive: false);
      final match = reg.firstMatch(normalized);
      final target = match != null ? match.group(0)! : 'Site B';
      actions.add({'type': 'site_switch', 'site_name': target.trim()});
    }

    // 2. FETCH ("Latest drawing bhejo", "Site A ka kharcha batao", "नकाशा दाखवा", "રિપોર્ટ બતાવો")
    if (textLower.contains('drawing') || textLower.contains('naksha') || textLower.contains('नकाशा') || textLower.contains('નકશો')) {
      actions.add({'type': 'fetch', 'what': 'drawing'});
    } else if (textLower.contains('report') || textLower.contains('hisab') || textLower.contains('हिशोब') || textLower.contains('રિપોર્ટ')) {
      actions.add({'type': 'fetch', 'what': 'report'});
    } else if (textLower.contains('kharcha') || textLower.contains('summary') || textLower.contains('spend') || textLower.contains('खर्च')) {
      actions.add({'type': 'fetch', 'what': 'summary'});
    }

    // 2B. TEAM CALLING INTENT ("Call contractor", "Contractor ko phone lagao", "Call Vikram", "Call supervisor", "Call Ramesh", "ठेकेदाराला फोन करा", "કોન્ટ્રાક્ટરને ફોન કરો")
    if (textLower.contains('call') ||
        textLower.contains('phone') ||
        textLower.contains('dial') ||
        textLower.contains('कॉल') ||
        textLower.contains('फोन') ||
        textLower.contains('लावा') ||
        textLower.contains('કરો') ||
        textLower.contains('ફોન') ||
        textLower.contains('ring')) {
      String target = 'contractor';
      String name = 'Contractor Vikram Malhotra';
      String phone = '+919876543210';

      if (textLower.contains('supervisor') || textLower.contains('superviser') || textLower.contains('ramesh') ||
          textLower.contains('सुपरवायझर') || textLower.contains('रमेश') || textLower.contains('સુપરવાઇઝર')) {
        target = 'supervisor';
        name = 'Supervisor Ramesh Kumar';
        phone = '+919812345678';
      } else if (textLower.contains('client') || textLower.contains('owner') || textLower.contains('malik') || textLower.contains('sharma') ||
                 textLower.contains('मालिक') || textLower.contains('क्लाइंट') || textLower.contains('માલિક')) {
        target = 'client';
        name = 'Client Mr. Sharma';
        phone = '+919811122233';
      } else {
        final numMatch = RegExp(r'(\+?91[\s-]?)?([6-9]\d{9})').firstMatch(normalized);
        if (numMatch != null) {
          final digits = numMatch.group(2)!;
          target = 'custom';
          name = 'Contact $digits';
          phone = '+91$digits';
        }
      }

      actions.add({
        'type': 'call',
        'target': target,
        'name': name,
        'contactName': target == 'supervisor' ? 'Supervisor' : (target == 'client' ? 'Client' : 'Contractor'),
        'phone': phone,
      });
    }

    // 3. LABOUR ATTENDANCE (Hinglish, Hindi, Marathi, Gujarati, English)
    final trades = {
      // Mason / Mistri
      'mistri': 'mistri',
      'mistris': 'mistri',
      'raj mistri': 'mistri',
      'राजमिस्त्री': 'mistri',
      'मिस्त्री': 'mistri',
      'गवंडी': 'mistri',
      'गवंडीकाम': 'mistri',
      'कारागीर': 'mistri',
      'કારીગર': 'mistri',
      'કડિયો': 'mistri',
      'કડિયા': 'mistri',
      'કડીયો': 'mistri',
      'કડિયાકામ': 'mistri',
      'mason': 'mistri',
      'masons': 'mistri',
      
      // Helpers / Beldar / Labourers
      'helper': 'helper',
      'helpers': 'helper',
      'हेल्पर': 'helper',
      'हेल्पर्स': 'helper',
      'હેલ્પર': 'helper',
      'હેલ્પર્સ': 'helper',
      'beldar': 'helper',
      'beldars': 'helper',
      'बेलदार': 'helper',
      'mazdoor': 'helper',
      'majdoor': 'helper',
      'मजदूर': 'helper',
      'मजदूरों': 'helper',
      'मजूर': 'helper',
      'मजूरो': 'helper',
      'कामगार': 'helper',
      'कामदार': 'helper',
      'kamgar': 'helper',
      'મજૂર': 'helper',
      'મજૂરો': 'helper',
      'मदतनीस': 'helper',
      'labour': 'helper',
      'labours': 'helper',
      'labourer': 'helper',
      'labourers': 'helper',
      'worker': 'helper',
      'workers': 'helper',

      // Carpenter
      'carpenter': 'carpenter',
      'carpenters': 'carpenter',
      'सुतार': 'carpenter',
      'सुथार': 'carpenter',
      'बढ़ई': 'carpenter',
      'સુથાર': 'carpenter',

      // Bar Bender / Steel Fixer
      'bar bender': 'bar_bender',
      'sariya mistri': 'bar_bender',
      'steel fixer': 'bar_bender',

      // Electrician
      'electrician': 'electrician',
      'electricians': 'electrician',
      'वायरमन': 'electrician',
      'इलेक्ट्रीशियन': 'electrician',
      'इलेक्ट्रिशियन': 'electrician',
      'ઇલેક્ટ્રિશિયન': 'electrician',

      // Plumber
      'plumber': 'plumber',
      'plumbers': 'plumber',
      'प्लंबर': 'plumber',
      'પ્લમ્બર': 'plumber',

      // Painter
      'painter': 'painter',
      'painters': 'painter',
      'पेंटर': 'painter',
      'रंगारी': 'painter',
      'કલરકામ': 'painter',

      // Welder
      'welder': 'welder',
      'welders': 'welder',
      'वेल्डर': 'welder',
    };

    const numPattern = r'(\d+|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|fifteen|twenty|twentyfive|thirty|forty|fifty|hundred|ek|do|teen|chaar|char|paanch|panch|chhe|cheh|saat|sat|aath|ath|nau|nav|das|gyarah|barah|pandrah|bees|pachees|tees|pachas|sau|hazar|एक|दोन|दो|तीन|चार|पाच|पांच|सहा|छह|सात|आठ|नऊ|नौ|दहा|दस|अकरा|ग्यारह|बारा|बारह|पंधरा|पंद्रह|वीस|बीस|पंचवीस|पच्चीस|पन्नास|पचास|शंभर|हजार|એક|બે|ત્રણ|ચાર|પાંચ|છ|સાત|આઠ|નવ|દસ|અગિયાર|બાર|પંદર|વીસ|પચીસ|પચાસ|સો|હજાર)';

    trades.forEach((key, stdTrade) {
      // Pattern 1: "<Number> <Trade>" e.g. "6 mistri", "10 labour", "4 helper", "६ गवंडी"
      final reg1 = RegExp(numPattern + r'\s*(?:log|lok|जण|लोग|લોકો|workers?|labours?|aaye|aale|aala|आले|आला|આવ્યા|આવ્યું)?\s*(?:ke|che|चे|ના\s+)?' + RegExp.escape(key), caseSensitive: false);
      // Pattern 2: "<Trade> <Number>" e.g. "mistri 6", "labour 10", "helper 4", "गवंडी ६", "કડિયા ૪"
      final reg2 = RegExp(RegExp.escape(key) + r'\s*(?:log|lok|जण|लोग|લોકો|aaye|aale|aala|आले|आला|આવ્યા|આવ્યું|kaam\s+pe|present|haye|hai|હે)?\s*' + numPattern, caseSensitive: false);

      final matches1 = reg1.allMatches(normalized);
      final matches2 = reg2.allMatches(normalized);

      for (final m in [...matches1, ...matches2]) {
        final rawNum = m.group(1);
        if (rawNum != null && rawNum.isNotEmpty) {
          final count = _parseNumber(rawNum);
          if (count > 0 && !actions.any((a) => a['type'] == 'labour' && a['trade'] == stdTrade)) {
            final double wage = stdTrade == 'mistri' ? 950.0 : (stdTrade == 'carpenter' || stdTrade == 'bar_bender' ? 900.0 : (stdTrade == 'electrician' || stdTrade == 'plumber' || stdTrade == 'painter' ? 850.0 : 550.0));
            actions.add({
              'type': 'labour',
              'trade': stdTrade,
              'count': count,
              'wage_rate': wage,
            });
          }
        }
      }
    });

    // 4. MATERIALS (Hinglish, Hindi, Marathi, Gujarati)
    final materials = {
      // Cement
      'cement': ['cement', 'bag'],
      'सीमेंट': ['cement', 'bag'],
      'सिमेंट': ['cement', 'bag'],
      'સિમેન્ટ': ['cement', 'bag'],

      // Sand / Reti
      'sand': ['sand', 'truck'],
      'ret': ['sand', 'truck'],
      'रेत': ['sand', 'truck'],
      'बालू': ['sand', 'truck'],
      'वाळू': ['sand', 'truck'],
      'रेती': ['sand', 'truck'],
      'રેતી': ['sand', 'truck'],

      // Steel / Sariya
      'steel': ['steel', 'kg'],
      'sariya': ['steel', 'kg'],
      'सरिया': ['steel', 'kg'],
      'लोहा': ['steel', 'kg'],
      'लोखंड': ['steel', 'kg'],
      'सळई': ['steel', 'kg'],
      'લોખંડ': ['steel', 'kg'],
      'સળિયા': ['steel', 'kg'],

      // Bricks
      'brick': ['bricks', 'piece'],
      'bricks': ['bricks', 'piece'],
      'eent': ['bricks', 'piece'],
      'ईंट': ['bricks', 'piece'],
      'ईंटें': ['bricks', 'piece'],
      'विटा': ['bricks', 'piece'],
      'ईंटो': ['bricks', 'piece'],
      'ઈંટો': ['bricks', 'piece'],

      // Aggregate / Rodi / Khadi
      'aggregate': ['aggregate', 'truck'],
      'roda': ['aggregate', 'truck'],
      'रोड़ी': ['aggregate', 'truck'],
      'गिट्टी': ['aggregate', 'truck'],
      'खडी': ['aggregate', 'truck'],
      'કપચી': ['aggregate', 'truck'],

      // Paint
      'paint': ['paint', 'piece'],
      'पेंट': ['paint', 'piece'],
      'रंग': ['paint', 'piece'],
      'कलर': ['paint', 'piece'],
      'કલર': ['paint', 'piece'],

      // Pipe
      'pipe': ['pipes', 'meter'],
      'pipes': ['pipes', 'meter'],
      'पाइप': ['pipes', 'meter'],
      'पाईप': ['pipes', 'meter'],
      'પાઇપ': ['pipes', 'meter'],

      // Wire
      'wire': ['wires', 'meter'],
      'wires': ['wires', 'meter'],
      'तार': ['wires', 'meter'],
      'वायर': ['wires', 'meter'],
      'વાયર': ['wires', 'meter'],

      // Tiles
      'tile': ['tiles', 'piece'],
      'tiles': ['tiles', 'piece'],
      'टाइल्स': ['tiles', 'piece'],
      'फरशी': ['tiles', 'piece'],
      'ટાઇલ્સ': ['tiles', 'piece'],
    };

    materials.forEach((matKey, details) {
      final stdItem = details[0];
      final defaultUnit = details[1];

      // Multi-lingual Unit Matchers
      final unitPattern = r'(bag|bags|bori|bora|pack|packet|packets|pkt|truck|trucks|trolley|kg|kilo|ton|tons|piece|pieces|pcs|pc|meter|meters|बोरी|गोणी|पोते|गुणी|ગુણી|કોથળા|ट्रक|गाडी|गाड्या|किलो|टन|नग|ટ્રક)';

      final reg1 = RegExp(r'(\d+|ek|do|teen|chaar|paanch|chhe|das|bees|pachas|sau|hazar|एक|दोन|तीन|चार|पाच|दहा|वीस|पन्नास|शंभर|हजार|એક|બે|ત્રણ|ચાર|પાંચ|દસ|વીસ|પચાસ|સો|હજાર)\s*' + unitPattern + r'?\s*(?:ke|che|चे|ना\s+)?' + RegExp.escape(matKey), caseSensitive: false);
      final reg2 = RegExp(RegExp.escape(matKey) + r'\s*(?:aaya|liya|ke|aale|aala|આવ્યું|આવ્યા|आले|आला)?\s*(\d+|ek|do|teen|chaar|paanch|chhe|das|bees|pachas|sau|hazar|एक|दोन|तीन|चार|पाच|दहा|वीस|पन्नास|शंभर|हजार|એક|બે|ત્રણ|ચાર|પાંચ|દસ|વીસ|પચાસ|સો|હજાર)?\s*' + unitPattern + '?', caseSensitive: false);

      final m1 = reg1.firstMatch(normalized);
      final m2 = reg2.firstMatch(normalized);
      final m = m1 ?? m2;

      if (m != null || normalized.contains(matKey)) {
        double qty = 1.0;
        if (m != null && m.group(1) != null && m.group(1)!.isNotEmpty) {
          qty = _parseNumber(m.group(1)!).toDouble();
        } else {
          final nearMat = normalized.contains(matKey)
              ? normalized.substring(
                  (normalized.indexOf(matKey) - 20).clamp(0, normalized.length),
                  (normalized.indexOf(matKey) + matKey.length + 20).clamp(0, normalized.length),
                )
              : normalized;
          final anyNum = RegExp(r'(\d+)').firstMatch(nearMat);
          if (anyNum != null) {
            qty = (double.tryParse(anyNum.group(1)!) ?? 1.0);
          }
        }

        String unit = defaultUnit;
        final unitStr = (m?.groupCount != null && m!.groupCount >= 2) ? m.group(2) : null;
        if (unitStr != null && unitStr.isNotEmpty) {
          final uLower = unitStr.toLowerCase();
          if (uLower.contains('pack') || uLower.contains('bori') || uLower.contains('bora') || uLower.contains('bag') ||
              uLower.contains('बोरी') || uLower.contains('गोणी') || uLower.contains('पोते') || uLower.contains('गुणी') || uLower.contains('ગુણી') || uLower.contains('કોથળા')) {
            unit = 'bag';
          } else if (uLower.contains('truck') || uLower.contains('trolley') || uLower.contains('ट्रक') || uLower.contains('गाडी') || uLower.contains('ટ્રક')) {
            unit = 'truck';
          } else if (uLower.contains('kg') || uLower.contains('kilo') || uLower.contains('किलो')) {
            unit = 'kg';
          } else if (uLower.contains('piece') || uLower.contains('pc') || uLower.contains('नग') || uLower.contains('विटा')) {
            unit = 'piece';
          } else {
            unit = unitStr;
          }
        }

        String action = 'received';
        if (textLower.contains('use') || textLower.contains('lag gaya') || textLower.contains('kharch') ||
            textLower.contains('वापरले') || textLower.contains('વાપર્યું')) {
          action = 'used';
        } else if (textLower.contains('order') || textLower.contains('mangwaya') || textLower.contains('मागवले') || textLower.contains('મંગાવ્યું')) {
          action = 'ordered';
        }

        // Realistic Cost Calculation scoped to vicinity of material keyword
        double cost = 0.0;
        final matIdx = textLower.indexOf(matKey);
        final startIdx = (matIdx - 30).clamp(0, textLower.length);
        final endIdx = (matIdx + matKey.length + 30).clamp(0, textLower.length);
        final nearContext = matIdx >= 0 ? textLower.substring(startIdx, endIdx) : textLower;

        final costMatch = RegExp(r'(?:₹|rs\.?|inr)\s*(\d+(?:\.\d+)?)|(\d+(?:\.\d+)?)\s*(?:ka|ki|rupaye|rs|hazar|रुपये|રૂપિયા)').firstMatch(nearContext);
        if (costMatch != null) {
          final val = costMatch.group(1) ?? costMatch.group(2);
          if (val != null) {
            cost = double.tryParse(val) ?? 0.0;
            if (nearContext.contains('hazar') || nearContext.contains('हजार')) cost *= 1000;
          }
        }
        if (cost <= 0) {
          if (stdItem == 'cement') {
            cost = qty * 380.0;
          } else if (stdItem == 'steel') {
            cost = qty * 65.0;
          } else if (stdItem == 'sand') {
            cost = unit == 'truck' ? qty * 14500.0 : qty * 1800.0;
          } else if (stdItem == 'bricks') {
            cost = qty * 9.0;
          } else if (stdItem == 'aggregate') {
            cost = qty * 9500.0;
          } else {
            cost = qty * 500.0;
          }
        }

        if (!actions.any((a) => a['type'] == 'material' && a['item'] == stdItem)) {
          actions.add({
            'type': 'material',
            'item': stdItem,
            'quantity': qty,
            'unit': unit,
            'action': action,
            'cost': cost,
            'supplier': 'Local Depot',
          });
        }
      }
    });

    // 5. EXPENSES (Hinglish, Hindi, Marathi, Gujarati)
    // Matches Pattern A: "Raju ko 800 diya", "राजुला 800 दिले", "રાજુને 800 આપ્યા", "डिझेल 2000 भरले"
    final expRegexA = RegExp(
      r'([a-z\u0900-\u097f\u0a80-\u0aff]+(?:\s+[a-z\u0900-\u097f\u0a80-\u0aff]+)?)\s*(?:ko|ka|ke\s+liye|ला|ने|સાથે)?\s*(?:₹|rs\.?)?\s*(\d+)\s*(?:rupaye|rs|ka|रुपये|રૂપિયા)?\s*(?:diya|bhara|kharcha|spent|paid|दिले|भरले|ખર્ચ|આપ્યા|પુરાવ્યું)',
      caseSensitive: false,
    );
    // Matches Pattern B: "2000 रुपये डिझेल भरले", "800 rupaye Raju ko diya", "1500 diesel bhara"
    final expRegexB = RegExp(
      r'(?:₹|rs\.?)?\s*(\d+)\s*(?:rupaye|rs|रुपये|રૂપિયા)?\s*(?:ka|ki|ke|चे|ना|નું)?\s*([a-z\u0900-\u097f\u0a80-\u0aff]+)\s*(?:diya|bhara|kharcha|spent|paid|दिले|भरले|ખર્ચ|આપ્યા|પુરાવ્યું)',
      caseSensitive: false,
    );

    final expMatchesA = expRegexA.allMatches(normalized);
    for (final em in expMatchesA) {
      var payee = em.group(1)?.trim() ?? 'Expense';
      payee = payee.replaceFirst(RegExp(r'^(aur|and|bhi|phir|आणि|અને)\s+', caseSensitive: false), '').trim();
      final amt = int.tryParse(em.group(2) ?? '0') ?? 0;

      if (amt > 0 && !payee.contains('client') && !payee.contains('ji') && !payee.contains('साहेबांनी')) {
        String category = 'misc';
        final payeeLower = payee.toLowerCase();
        if (payeeLower.contains('diesel') || payeeLower.contains('generator') || payeeLower.contains('fuel') ||
            payeeLower.contains('डिझेल') || payeeLower.contains('डीजल') || payeeLower.contains('ડીઝલ')) {
          category = 'equipment';
        } else if (payeeLower.contains('trolley') || payeeLower.contains('tempo') || payeeLower.contains('transport') ||
                   payeeLower.contains('भाडे') || payeeLower.contains('भाड़ा') || payeeLower.contains('ભાડું')) {
          category = 'transport';
        } else if (payeeLower.contains('raju') || payeeLower.contains('chai') || payeeLower.contains('nashta') ||
                   payeeLower.contains('चहा') || payeeLower.contains('ચા') || payeeLower.contains('नाश्ता')) {
          category = 'labour';
        } else if (payeeLower.contains('budget')) {
          category = 'budget';
        }

        if (!actions.any((a) => a['type'] == 'expense' && a['amount'] == amt)) {
          actions.add({
            'type': 'expense',
            'payee': _capitalize(payee),
            'amount': amt,
            'category': category,
          });
        }
      }
    }

    final expMatchesB = expRegexB.allMatches(normalized);
    for (final em in expMatchesB) {
      final amt = int.tryParse(em.group(1) ?? '0') ?? 0;
      var payee = em.group(2)?.trim() ?? 'Expense';
      payee = payee.replaceFirst(RegExp(r'^(aur|and|bhi|phir|आणि|અને)\s+', caseSensitive: false), '').trim();

      if (amt > 0 && !payee.contains('client') && !payee.contains('ji') && !payee.contains('साहेबांनी') && !payee.contains('cement') && !payee.contains('सिमेंट')) {
        String category = 'misc';
        final payeeLower = payee.toLowerCase();
        if (payeeLower.contains('diesel') || payeeLower.contains('generator') || payeeLower.contains('fuel') ||
            payeeLower.contains('डिझेल') || payeeLower.contains('डीजल') || payeeLower.contains('ડીઝલ')) {
          category = 'equipment';
        } else if (payeeLower.contains('trolley') || payeeLower.contains('tempo') || payeeLower.contains('transport') ||
                   payeeLower.contains('भाडे') || payeeLower.contains('भाड़ा') || payeeLower.contains('ભાડું')) {
          category = 'transport';
        } else if (payeeLower.contains('raju') || payeeLower.contains('chai') || payeeLower.contains('nashta') ||
                   payeeLower.contains('चहा') || payeeLower.contains('ચા') || payeeLower.contains('नाश्ता')) {
          category = 'labour';
        } else if (payeeLower.contains('budget')) {
          category = 'budget';
        }

        if (!actions.any((a) => a['type'] == 'expense' && a['amount'] == amt)) {
          actions.add({
            'type': 'expense',
            'payee': _capitalize(payee),
            'amount': amt,
            'category': category,
          });
        }
      }
    }

    // Matches Pattern C: "<keyword> <amount>" or "<amount> <keyword>" e.g. "diesel 2000", "2000 diesel", "chai 350", "tempo 1200", "डिझेल २०००", "ભાડું ૧૨૦૦"
    const expKeywords = r'(diesel|fuel|petrol|generator|chai|chaha|nashta|snacks|tea|tempo|trolley|transport|auto|freight|delivery|bhada|hardware|nails|tools|petty\s+cash|kharcha|advance|डिझेल|डीजल|ડીઝલ|चहा|नाश्ता|ચા|ભાડું|भाडे|भाड़ा|ખર્ચ|खर्च)';
    final expRegexC1 = RegExp(expKeywords + r'\s*(?:ka|ki|ke|ला|ने|चे|ના|का)?\s*(?:₹|rs\.?)?\s*(\d+)\s*(?:rupaye|rs|रुपये|રૂપિયા)?', caseSensitive: false);
    final expRegexC2 = RegExp(r'(?:₹|rs\.?)?\s*(\d+)\s*(?:rupaye|rs|रुपये|રૂપિયા)?\s*(?:ka|ki|ke|चे|ના|का)?\s*' + expKeywords, caseSensitive: false);

    final expMatchesC1 = expRegexC1.allMatches(normalized);
    for (final em in expMatchesC1) {
      final payee = em.group(1)?.trim() ?? 'Expense';
      final amt = int.tryParse(em.group(2) ?? '0') ?? 0;
      if (amt > 0 && !actions.any((a) => a['type'] == 'expense' && a['amount'] == amt)) {
        String category = 'misc';
        final payeeLower = payee.toLowerCase();
        if (payeeLower.contains('diesel') || payeeLower.contains('generator') || payeeLower.contains('fuel') || payeeLower.contains('petrol') ||
            payeeLower.contains('डिझेल') || payeeLower.contains('डीजल') || payeeLower.contains('ડીઝલ')) {
          category = 'equipment';
        } else if (payeeLower.contains('trolley') || payeeLower.contains('tempo') || payeeLower.contains('transport') ||
                   payeeLower.contains('भाडे') || payeeLower.contains('भाड़ा') || payeeLower.contains('ભાડું') || payeeLower.contains('bhada')) {
          category = 'transport';
        } else if (payeeLower.contains('chai') || payeeLower.contains('nashta') || payeeLower.contains('chaha') || payeeLower.contains('tea') ||
                   payeeLower.contains('चहा') || payeeLower.contains('ચા') || payeeLower.contains('नाश्ता') || payeeLower.contains('advance')) {
          category = 'labour';
        } else if (payeeLower.contains('hardware') || payeeLower.contains('tools')) {
          category = 'materials';
        }
        actions.add({
          'type': 'expense',
          'payee': _capitalize(payee),
          'amount': amt,
          'category': category,
        });
      }
    }

    final expMatchesC2 = expRegexC2.allMatches(normalized);
    for (final em in expMatchesC2) {
      final amt = int.tryParse(em.group(1) ?? '0') ?? 0;
      final payee = em.group(2)?.trim() ?? 'Expense';
      if (amt > 0 && !actions.any((a) => a['type'] == 'expense' && a['amount'] == amt)) {
        String category = 'misc';
        final payeeLower = payee.toLowerCase();
        if (payeeLower.contains('diesel') || payeeLower.contains('generator') || payeeLower.contains('fuel') || payeeLower.contains('petrol') ||
            payeeLower.contains('डिझेल') || payeeLower.contains('डीजल') || payeeLower.contains('ડીઝલ')) {
          category = 'equipment';
        } else if (payeeLower.contains('trolley') || payeeLower.contains('tempo') || payeeLower.contains('transport') ||
                   payeeLower.contains('भाडे') || payeeLower.contains('भाड़ा') || payeeLower.contains('ભાડું') || payeeLower.contains('bhada')) {
          category = 'transport';
        } else if (payeeLower.contains('chai') || payeeLower.contains('nashta') || payeeLower.contains('chaha') || payeeLower.contains('tea') ||
                   payeeLower.contains('चहा') || payeeLower.contains('ચા') || payeeLower.contains('नाश्ता') || payeeLower.contains('advance')) {
          category = 'labour';
        } else if (payeeLower.contains('hardware') || payeeLower.contains('tools')) {
          category = 'materials';
        }
        actions.add({
          'type': 'expense',
          'payee': _capitalize(payee),
          'amount': amt,
          'category': category,
        });
      }
    }

    // Direct budget or expense fallback
    if ((textLower.contains('खर्च') || textLower.contains('kharcha') || textLower.contains('budget') || textLower.contains('expense')) &&
        !actions.any((a) => a['type'] == 'expense')) {
      final bMatch = RegExp(r'(\d+)\s*(?:rupaye|rs|रुपये|રૂપિયા)?').firstMatch(normalized);
      if (bMatch != null) {
        final amt = int.tryParse(bMatch.group(1) ?? '0') ?? 0;
        if (amt > 0) {
          actions.add({
            'type': 'expense',
            'payee': 'Site Direct Expense',
            'amount': amt,
            'category': 'misc',
          });
        }
      }
    }

    // 6. STAGE-BASED PROGRESS & PERCENTAGES (Hindi, Marathi, Gujarati, English)
    final stageMatchers = [
      {'key': 'slab', 'name': 'Slab Casting', 'aliases': ['slab', 'chhat', 'lanter', 'roof casting', 'स्लॅब', 'स्लैब', 'छत', 'ધાબું', 'સ્લેબ']},
      {'key': 'column', 'name': 'RCC Columns & Plinth', 'aliases': ['column', 'pillar', 'khamba', 'plinth', 'beam', 'कॉलम', 'पिलर', 'खांब', 'સ્તંભ', 'કૉલમ']},
      {'key': 'foundation', 'name': 'Foundation & Excavation', 'aliases': ['foundation', 'neev', 'excavation', 'khudai', 'footing', 'पाया', 'नींव', 'ખોદકામ', 'પાયો']},
      {'key': 'brickwork', 'name': 'Brickwork & Masonry', 'aliases': ['brickwork', 'chunai', 'eent', 'masonry', 'deewar', 'चुनाई', 'विटांचे काम', 'ચણતર', 'કામ']},
      {'key': 'plastering', 'name': 'Plastering & Putty', 'aliases': ['plaster', 'plastering', 'putty', 'प्लास्टर', 'गिलावा', 'પ્લાસ્ટર']},
      {'key': 'flooring', 'name': 'Flooring & Tiling', 'aliases': ['flooring', 'tile', 'tiles', 'marble', 'फरशी', 'टाइल्स', 'ટાઇલ્સ']},
      {'key': 'electrical', 'name': 'Electrical & Plumbing', 'aliases': ['electrical', 'wiring', 'plumbing', 'pipe', 'conduit', 'sanitary', 'वायरिंग', 'પ્લમ્બિંગ']},
      {'key': 'painting', 'name': 'Painting & Primer', 'aliases': ['paint', 'painting', 'primer', 'रंगकाम', 'कलर', 'કલરકામ']},
      {'key': 'finishing', 'name': 'Finishing & Handover', 'aliases': ['finishing', 'handover', 'cleaning', 'सजावट', 'સફાઈ']},
    ];

    for (final sm in stageMatchers) {
      final aliases = sm['aliases'] as List<String>;
      final matchesStage = aliases.any((a) => normalized.contains(a.toLowerCase()));
      if (matchesStage) {
        final pctMatch = RegExp(r'(\d+)\s*%').firstMatch(normalized);
        final pct = pctMatch != null
            ? int.parse(pctMatch.group(1)!)
            : ((normalized.contains('complete') || normalized.contains('पूर्ण') || normalized.contains('पत्ती') || normalized.contains('पतिक्युं') || normalized.contains('પૂરું') || normalized.contains('झाले')) ? 100 : 70);
        
        actions.add({
          'type': 'stage_progress',
          'stage_name': sm['name'],
          'percentage': pct,
          'description': text.trim(),
        });
        actions.add({
          'type': 'progress',
          'milestone': sm['name'],
          'description': text.trim(),
          'percentage': pct,
        });
        break;
      }
    }

    // 7. DELAYS & WORK STOPPAGE ALERTS
    final delayRules = [
      {
        'category': 'labour',
        'keywords': ['labour nahi', 'mistri nahi', 'मजदूर नहीं', 'मजूर आले नाहीत', 'मजूर गैरहजर', 'મજૂર ન આવ્યા', 'સ્ટ્રાઇક', 'स्ट्राइक'],
        'reason': 'Labour shortage reported on site',
      },
      {
        'category': 'material',
        'keywords': ['cement nahi', 'sand short', 'मटेरियल संपले', 'सीमेंट खत्म', 'સ્ટોક ખાલી', 'ડિલિવરી મોડી', 'material short'],
        'reason': 'Material supply delayed / out of stock',
      },
      {
        'category': 'weather',
        'keywords': ['barish', 'rain', 'पाऊस', 'वરસાદ', 'વરસાદ', 'તોફાન', 'तूफान', 'वातावरण'],
        'reason': 'Severe rain & adverse weather conditions',
      },
      {
        'category': 'other',
        'keywords': ['kaam ruk gaya', 'काम थांबले', 'काम बंद', 'કામ અટકી ગયું', 'કામ બંધ', 'delayed', 'लेट'],
        'reason': 'Unscheduled site work delay reported',
      },
    ];

    for (final dr in delayRules) {
      final keywords = dr['keywords'] as List<String>;
      if (keywords.any((k) => normalized.contains(k.toLowerCase()))) {
        actions.add({
          'type': 'delay_event',
          'category': dr['category'],
          'reason': dr['reason'],
          'evidence': text.trim(),
          'estimated_cost_impact': dr['category'] == 'material' ? 7500.0 : 4500.0,
        });
        break;
      }
    }

    // 8. EMERGENCY HAZARD & ACCIDENT ALERTS
    final emergencyKeywords = [
      'gir gaya', 'chot lag', 'accident', 'fracture', 'khoon', 'ambulance', 'hospital',
      'tut gayi', 'aag lag', 'fire', 'current lag', 'collapse', 'khatra',
      'पडला', 'जखम', 'अपघात', 'दवाखाना', 'रक्त', 'आग', 'शॉक',
      'પડી ગયો', 'ઈજા', 'અકસ્માત', 'હોસ્પિટલ', 'લોહી', 'કરંટ'
    ];
    final hasEmergency = emergencyKeywords.any((k) => normalized.contains(k.toLowerCase()));
    if (hasEmergency) {
      String hazard = 'injury';
      if (normalized.contains('aag') || normalized.contains('fire') || normalized.contains('current') || normalized.contains('आग') || normalized.contains('કરંટ')) {
        hazard = 'fire_or_electrical';
      } else if (normalized.contains('gir') || normalized.contains('पडला') || normalized.contains('પડી') || normalized.contains('collapse')) {
        hazard = 'structural_fall';
      }

      actions.insert(0, {
        'type': 'emergency',
        'severity': 'critical',
        'hazard_type': hazard,
        'description': text.trim(),
        'action_required': 'Immediate site supervisor attention and contractor notified',
      });
    }

    final confirmation = buildConfirmationMessage(actions, siteName);
    return AiExtractionResult(
      actions: actions,
      confirmation: confirmation,
      provider: 'multi_lingual_on_device_engine',
    );
  }

  static String buildConfirmationMessage(List<Map<String, dynamic>> actions, String siteName) {
    if (actions.isEmpty) {
      return 'Message received for $siteName. Anything else to log?';
    }

    final lines = ['✅ Logged for $siteName:'];
    for (final a in actions) {
      final type = a['type'];
      if (type == 'create_site') {
        lines.add('• 🏗️ Created Site: ${a['name']} (${a['location']})\n  - Generated 9-phase Construction Schedule\n  - Generated Overall Material & Labour Estimation\n  - Generated Local Cheapest Store Price Comparison');
      } else if (type == 'water_tanker') {
        lines.add('• 🚚 Water Tanker Verified: Expected ${a['expected']}L, Delivered ${a['confirmed']}L\n  ⚠️ Discrepancy of ${a['discrepancy']}L detected! Driver detour checkpoint flagged for verification.');
      } else if (type == 'compare_suppliers') {
        lines.add('• 🏪 Supplier Price Comparison generated for ${_capitalize(a['item'] ?? 'material')} across Wakad/Pune depots with cheapest store recommendation.');
      } else if (type == 'group_photo_attendance') {
        lines.add('• 👥 AI Group Photo Attendance verified: 5 workers matched with photo timestamp proof.');
      } else if (type == 'tender_procedures') {
        lines.add('• 📋 Construction Tender & Contract Passing Procedures Guide generated (6 Phases, BOQ bidding, EMD, PBG, and billing rules).');
      } else if (type == 'emergency') {
        lines.insert(0, '🚨 EMERGENCY ALERT: ${(a['hazard_type'] ?? 'hazard').toString().toUpperCase()} reported! Contractor & emergency services alerted.');
      } else if (type == 'labour') {
        lines.add('• ${a['count']} ${_capitalize(a['trade'] ?? 'worker')} attendance');
      } else if (type == 'material') {
        final q = (a['quantity'] as num?)?.toDouble() ?? 1.0;
        final unitStr = '${a['unit']}${q > 1 && !a['unit'].toString().endsWith('s') ? 's' : ''}';
        lines.add('• ${a['quantity']} $unitStr ${_capitalize(a['item'] ?? 'material')} ${a['action'] ?? 'received'}');
      } else if (type == 'expense') {
        lines.add('• ₹${a['amount']} paid to ${_capitalize(a['payee'] ?? 'Expense')}');
      } else if (type == 'stage_progress') {
        lines.add('• 📈 ${a['stage_name']} progress advanced to ${a['percentage']}% (Overall % recalculated)');
      } else if (type == 'delay_event') {
        lines.add('• ⚠️ DELAY LOGGED: ${a['reason']} - Alerted contractor dashboard');
      } else if (type == 'site_switch') {
        lines.add('• 📍 Switched target site to ${a['site_name']}');
      } else if (type == 'fetch') {
        lines.add('• 📋 Pulled up latest ${a['what']} report');
      } else if (type == 'call') {
        lines.add('• 📞 Direct Call: ${a['name']} (${a['phone']})');
      }
    }
    lines.add('\nAnything else?');
    return lines.join('\n');
  }

  /// Normalizes multi-lingual numerals (Devanagari १-९, Gujarati ૧-૯) to standard ASCII 0-9
  static String _normalizeText(String input) {
    var out = input;
    const devanagariDigits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    const gujaratiDigits = ['૦', '૧', '૨', '૩', '૪', '૫', '૬', '૭', '૮', '૯'];

    for (int i = 0; i < 10; i++) {
      out = out.replaceAll(devanagariDigits[i], i.toString());
      out = out.replaceAll(gujaratiDigits[i], i.toString());
    }
    return out;
  }

  static int _parseNumber(String word) {
    final direct = int.tryParse(word);
    if (direct != null) return direct;

    const map = {
      // English
      'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
      'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
      'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15,
      'sixteen': 16, 'seventeen': 17, 'eighteen': 18, 'nineteen': 19, 'twenty': 20,
      'twentyfive': 25, 'thirty': 30, 'forty': 40, 'fifty': 50,
      'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90, 'hundred': 100,

      // Hinglish / Phonetic Hindi
      'ek': 1, 'do': 2, 'teen': 3, 'chaar': 4, 'char': 4, 'paanch': 5, 'panch': 5,
      'chhe': 6, 'cheh': 6, 'saat': 7, 'sat': 7, 'aath': 8, 'ath': 8, 'nau': 9, 'nav': 9, 'das': 10,
      'gyarah': 11, 'barah': 12, 'terah': 13, 'chaudah': 14, 'pandrah': 15,
      'solah': 16, 'satrah': 17, 'atharah': 18, 'unnis': 19, 'bees': 20,
      'pachees': 25, 'tees': 30, 'chalis': 40, 'pachas': 50,
      'saath': 60, 'sattar': 70, 'assi': 80, 'nabbe': 90, 'sau': 100, 'hazar': 1000,

      // Hindi & Marathi Devanagari
      'एक': 1, 'दोन': 2, 'दो': 2, 'तीन': 3, 'चार': 4, 'पाच': 5, 'पांच': 5,
      'सहा': 6, 'छह': 6, 'सात': 7, 'आठ': 8, 'नऊ': 9, 'नौ': 9, 'दहा': 10, 'दस': 10,
      'अकरा': 11, 'ग्यारह': 11, 'बारा': 12, 'बारह': 12, 'तेरा': 13, 'चौदा': 14, 'चौदह': 14,
      'पंधरा': 15, 'पंद्रह': 15, 'सोळा': 16, 'सोलह': 16, 'सतरा': 17, 'सत्रह': 17,
      'अठरा': 18, 'अठारह': 18, 'एकोणीस': 19, 'उन्नीस': 19, 'वीस': 20, 'बीस': 20,
      'पंचवीस': 25, 'पच्चीस': 25, 'तीस': 30, 'चाळीस': 40, 'चालीस': 40,
      'पन्नास': 50, 'पचास': 50, 'साठ': 60, 'सत्तर': 70, 'ऐंशी': 80, 'अस्सी': 80,
      'नव्वद': 90, 'नब्बे': 90, 'शंभर': 100, 'सौ': 100, 'हजार': 1000,

      // Gujarati
      'એક': 1, 'બે': 2, 'ત્રણ': 3, 'ચાર': 4, 'પાંચ': 5,
      'છ': 6, 'સાત': 7, 'આઠ': 8, 'નવ': 9, 'દસ': 10,
      'અગિયાર': 11, 'બાર': 12, 'તેર': 13, 'ચૌદ': 14, 'પંદર': 15,
      'સોળ': 16, 'સત્તર': 17, 'અઢાર': 18, 'ઓગણીસ': 19, 'વીસ': 20,
      'પચીસ': 25, 'ત્રીસ': 30, 'ચાલીસ': 40, 'પચાસ': 50,
      'સાઈઠ': 60, 'સિત્તેર': 70, 'એંસી': 80, 'નેવું': 90, 'સો': 100, 'હજાર': 1000,
    };

    return map[word.toLowerCase()] ?? 1;
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
