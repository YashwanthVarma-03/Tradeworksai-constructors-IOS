class MockData {
  static final MockData instance = MockData._internal();
  MockData._internal() {
    reset();
  }

  // Profile data
  late Map<String, dynamic> profile;

  // Work orders list
  late List<Map<String, dynamic>> workOrders;

  // Messages/Chat threads
  late List<Map<String, dynamic>> threads;

  // Availability Settings
  late Map<String, dynamic> availability;

  // Calendar manual blocks
  late List<Map<String, dynamic>> calendarBlocks;

  void reset() {
    profile = {
      'id': 'contractor-123',
      'name': 'Marcus Aurelius',
      'businessName': 'Aurelius Plumbing & HVAC',
      'email': 'marcus@aurelius.com',
      'phone': '(813) 555-1212',
      'logoUrl': 'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=100',
      'bio': 'Licensed plumbing and HVAC specialists serving the Tampa Bay area. Over 15 years of vetted experience in residential and commercial repair.',
      'rating': 4.9,
      'reviewCount': 34,
      'jobsCompleted': 156,
      'onTimeRate': '98%',
      'avgQuoteResponse': '2.4 hours',
      'membership': {
        'tier': 'D',
        'status': 'active', // 'active' or 'past_due'
        'fee': 99.00,
        'nextBilling': 'July 24, 2026',
      },
      'serviceArea': {
        'cities': ['Tampa', 'St. Petersburg', 'Clearwater', 'Brandon'],
        'radius': 25,
      },
      'services': [
        {'id': 'ac_tune_up', 'category': 'HVAC', 'name': 'AC Tune-Up', 'rate': 129.0, 'rateType': 'Fixed price', 'bookNow': true},
        {'id': 'drain_cleaning', 'category': 'Plumbing', 'name': 'Drain Cleaning', 'rate': 95.0, 'rateType': 'Fixed price', 'bookNow': true},
        {'id': 'ceiling_fan_install', 'category': 'Electrical', 'name': 'Ceiling Fan Install', 'rate': 150.0, 'rateType': 'Fixed price', 'bookNow': true},
        {'id': 'water_heater_replace', 'category': 'Plumbing', 'name': 'Water Heater Replacement', 'rate': 250.0, 'rateType': 'Starts at', 'bookNow': false},
      ],
      'license': {
        'type': 'State Certified Plumbing & Mechanical',
        'number': 'CFC142857',
        'expiry': 'December 31, 2027',
      },
      'insurance': {
        'carrier': 'Liberty Mutual General Liability',
        'policyNumber': 'GL-8273948-02',
        'expiry': 'October 15, 2026',
      },
      'reviews': [
        {
          'customerName': 'Diane R.',
          'rating': 5.0,
          'date': 'June 18, 2026',
          'comment': 'Marcus replaced our AC unit efficiently. Kept the workspace spotless. Highly recommended.',
          'reply': 'Thank you, Diane! Glad we could help get your AC running cool again.'
        },
        {
          'customerName': 'Carlos M.',
          'rating': 4.8,
          'date': 'June 10, 2026',
          'comment': 'Great communication, showed up right on time. Very professional plumbing work.',
          'reply': ''
        }
      ]
    };

    workOrders = [
      {
        'id': 4821,
        'workOrderNumber': 'TW-4821',
        'serviceName': 'Water Heater Replacement',
        'status': 'dispatched', // dispatched is mapped to 'Quote requested'
        'customerName': 'Diane R.',
        'customerType': 'Homeowner',
        'isPropertyManager': false,
        'phone': '(813) 555-4821',
        'address': '4112 Bayshore Blvd, Tampa, FL 33611',
        'accessNotes': 'Gate code: #4821. Park in the driveway. The water heater is in the garage utility closet.',
        'description': 'Water heater started leaking yesterday. Need a diagnostic and full replacement quote for a 40-gallon electric heater.',
        'isQuoteRequest': true,
        'isUrgent': false,
        'isEmergency': false,
        'scheduledDateLabel': '',
        'rateLine': 'Starts at \$250',
        'photosBefore': <String>[],
        'photosDuring': <String>[],
        'photosAfter': <String>[],
        'invoiceAmount': 0.0,
        'invoiceFileUrl': '',
        'quoteAmount': 0.0,
        'quoteNotes': '',
        'reschedulePending': false,
        'proposedTime': '',
      },
      {
        'id': 4790,
        'workOrderNumber': 'TW-4790',
        'serviceName': 'Quarterly AC Maintenance',
        'status': 'accepted', // accepted is mapped to 'Booked'
        'customerName': 'Westshore Property Group',
        'customerType': 'Property Manager',
        'isPropertyManager': true,
        'phone': '(813) 555-4790',
        'address': '202 Channelside Dr, Tampa, FL 33602',
        'accessNotes': 'Check in with concierge for key fob. Access to penthouse rooftop required.',
        'description': 'Regular quarterly inspection of units 1501-1504.',
        'isQuoteRequest': false,
        'isUrgent': false,
        'isEmergency': false,
        'scheduledDateLabel': 'Friday, June 26 · 1:00 PM - 3:00 PM',
        'rateLine': '\$120/hour',
        'photosBefore': <String>[],
        'photosDuring': <String>[],
        'photosAfter': <String>[],
        'invoiceAmount': 0.0,
        'invoiceFileUrl': '',
        'reschedulePending': true, // Reschedule flag is active
        'proposedTime': 'Jun 26, 1:00 PM',
      },
      {
        'id': 4805,
        'workOrderNumber': 'TW-4805',
        'serviceName': 'AC Tune-Up',
        'status': 'en_route',
        'customerName': 'Diane R.',
        'customerType': 'Homeowner',
        'isPropertyManager': false,
        'phone': '(813) 555-4805',
        'address': '4112 Bayshore Blvd, Tampa, FL 33611',
        'accessNotes': 'Text when 10 minutes away. Gate code: #4821.',
        'description': 'Standard seasonal HVAC tune-up and filter change.',
        'isQuoteRequest': false,
        'isUrgent': false,
        'isEmergency': false,
        'scheduledDateLabel': 'Today · 8:00 AM - 10:00 AM',
        'rateLine': '\$129 · Fixed price',
        'photosBefore': <String>[],
        'photosDuring': <String>[],
        'photosAfter': <String>[],
        'invoiceAmount': 0.0,
        'invoiceFileUrl': '',
        'reschedulePending': false,
      },
      {
        'id': 4810,
        'workOrderNumber': 'TW-4810',
        'serviceName': 'Drain Cleaning',
        'status': 'accepted',
        'customerName': 'Westshore Property Group',
        'customerType': 'PM',
        'isPropertyManager': true,
        'phone': '(813) 555-9000',
        'address': '210 Channelside Dr, Tampa, FL 33602',
        'accessNotes': 'Commercial building. Key box code: 2100. Work in suite 305.',
        'description': 'Break room sink is backing up completely. Standard drain snaking needed.',
        'isQuoteRequest': false,
        'isUrgent': true,
        'isEmergency': false,
        'scheduledDateLabel': 'Today · 11:30 AM - 1:30 PM',
        'rateLine': '\$150 · Fixed price',
        'photosBefore': <String>[],
        'photosDuring': <String>[],
        'photosAfter': <String>[],
        'invoiceAmount': 0.0,
        'invoiceFileUrl': '',
        'reschedulePending': false,
      },
      {
        'id': 4812,
        'workOrderNumber': 'TW-4812',
        'serviceName': 'Ceiling Fan Install',
        'status': 'accepted',
        'customerName': 'Carlos M.',
        'customerType': 'Homeowner',
        'isPropertyManager': false,
        'phone': '(813) 555-8812',
        'address': '905 W Azeele St, Tampa, FL 33606',
        'accessNotes': 'Park in front. Knock on side door. Friendly dog in yard.',
        'description': 'Replace old dining room fan with customer-provided fan.',
        'isQuoteRequest': false,
        'isUrgent': false,
        'isEmergency': false,
        'scheduledDateLabel': 'Today · 2:00 PM - 4:00 PM',
        'rateLine': '\$95 · Fixed price',
        'photosBefore': <String>[],
        'photosDuring': <String>[],
        'photosAfter': <String>[],
        'invoiceAmount': 0.0,
        'invoiceFileUrl': '',
        'reschedulePending': false,
      },
      {
        'id': 4750,
        'workOrderNumber': 'TW-4750',
        'serviceName': 'HVAC Filter Replacements',
        'status': 'completed',
        'customerName': 'Robert L.',
        'customerType': 'Homeowner',
        'isPropertyManager': false,
        'phone': '(813) 555-4750',
        'address': '1016 N Franklin St, Tampa, FL 33602',
        'accessNotes': 'No special instructions.',
        'description': 'Replace all filters in the dual zone system.',
        'isQuoteRequest': false,
        'isUrgent': false,
        'isEmergency': false,
        'scheduledDateLabel': 'June 22, 2026 · 10:00 AM',
        'rateLine': '\$85 · Fixed price',
        'photosBefore': ['https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=150'],
        'photosDuring': <String>[],
        'photosAfter': ['https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=150'],
        'invoiceAmount': 85.0,
        'invoiceFileUrl': 'https://tradeworksai.com/invoices/inv-4750.pdf',
        'reschedulePending': false,
      }
    ];

    threads = [
      {
        'id': 'thread-4805',
        'workOrderId': 4805,
        'customerName': 'Diane R.',
        'serviceName': 'AC Tune-Up',
        'status': 'en_route',
        'lastMessage': 'I am en route now and should be there in 15 minutes.',
        'lastMessageTime': '9:41 AM',
        'unread': false,
        'messages': [
          {'sender': 'customer', 'text': 'Are you still on track for 8 AM?', 'time': '7:45 AM'},
          {'sender': 'pro', 'text': 'Yes, loaded up my tools and departing shortly.', 'time': '7:48 AM'},
          {'sender': 'pro', 'text': 'I am en route now and should be there in 15 minutes.', 'time': '9:41 AM'}
        ]
      },
      {
        'id': 'thread-4821',
        'workOrderId': 4821,
        'customerName': 'Diane R.',
        'serviceName': 'Water Heater Replacement',
        'status': 'dispatched',
        'lastMessage': 'Hello, could you send the quote for the heater today?',
        'lastMessageTime': 'Yesterday',
        'unread': true,
        'messages': [
          {'sender': 'customer', 'text': 'Hello, could you send the quote for the heater today?', 'time': 'Yesterday'}
        ]
      }
    ];

    availability = {
      'isAcceptingBookings': true,
      'bufferMinutes': 30,
      'slotGranularity': 30,
      'minimumNoticeHours': 2,
      'concurrentCapacity': 1,
      'emergencySurcharge': 50.0,
      'emergencyEnabled': true,
      'workingHours': {
        'Monday': {'enabled': true, 'start': '08:00', 'end': '17:00'},
        'Tuesday': {'enabled': true, 'start': '08:00', 'end': '17:00'},
        'Wednesday': {'enabled': true, 'start': '08:00', 'end': '17:00'},
        'Thursday': {'enabled': true, 'start': '08:00', 'end': '17:00'},
        'Friday': {'enabled': true, 'start': '08:00', 'end': '17:00'},
        'Saturday': {'enabled': false, 'start': '09:00', 'end': '14:00'},
        'Sunday': {'enabled': false, 'start': '09:00', 'end': '14:00'},
      }
    };

    calendarBlocks = [
      {'id': 'block-1', 'title': 'Dentist Appointment', 'start': '2026-06-25T10:00:00', 'end': '2026-06-25T11:00:00'},
      {'id': 'block-2', 'title': 'Lunch Break', 'start': '2026-06-25T12:00:00', 'end': '2026-06-25T13:00:00'},
    ];
  }
}
