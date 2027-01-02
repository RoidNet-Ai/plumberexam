// A small content pack for widget tests. The real pack is the asset the app
// ships; a test that needed all 360 questions would be slow and would fail for
// reasons that have nothing to do with the screen under test.
Map<String, dynamic> fixtureContent() => {
      'revision': 'test',
      'sections': [
        {
          'id': 'tools',
          'en': 'Tools',
          'ar': 'الأدوات',
          'icon': 'tools',
          'blurbEn': 'Hand tools',
          'blurbAr': 'الأدوات اليدوية',
        },
        {
          'id': 'drain',
          'en': 'Drainage',
          'ar': 'الصرف',
          'icon': 'drain',
          'blurbEn': 'Traps and vents',
          'blurbAr': 'المصائد والتهوية',
        },
      ],
      'questions': [
        for (var i = 0; i < 4; i++)
          {
            'id': 'tools-0$i',
            'section': 'tools',
            'answer': 0,
            'source': 'IPC 2021 Section 605',
            'en': {
              'q': 'Tools question $i?',
              'choices': ['Right $i', 'Wrong $i a', 'Wrong $i b', 'Wrong $i c'],
              'why': 'Because the tool is used this way.',
            },
            'ar': {
              'q': 'سؤال أدوات $i؟',
              'choices': ['صحيح $i', 'خطأ $i أ', 'خطأ $i ب', 'خطأ $i ج'],
              'why': 'لأن الأداة تُستخدم بهذه الطريقة.',
            },
          },
        for (var i = 0; i < 4; i++)
          {
            'id': 'drain-0$i',
            'section': 'drain',
            'answer': 1,
            'source': 'IPC 2021 Section 1002',
            'en': {
              'q': 'Drain question $i?',
              'choices': ['Wrong $i a', 'Right $i', 'Wrong $i b', 'Wrong $i c'],
              'why': 'Because the trap holds a seal.',
            },
            'ar': {
              'q': 'سؤال صرف $i؟',
              'choices': ['خطأ $i أ', 'صحيح $i', 'خطأ $i ب', 'خطأ $i ج'],
              'why': 'لأن المصيدة تحفظ الختم.',
            },
          },
      ],
      'lessons': [
        {
          'id': 'lesson-tools-1',
          'section': 'tools',
          'minutes': 6,
          'source': 'IPC 2021 Chapter 6',
          'en': {
            'title': 'Tools lesson',
            'body': ['One.', 'Two.', 'Three.', 'Four.'],
            'points': ['A', 'B', 'C'],
          },
          'ar': {
            'title': 'درس الأدوات',
            'body': ['واحد.', 'اثنان.', 'ثلاثة.', 'أربعة.'],
            'points': ['أ', 'ب', 'ج'],
          },
        },
        {
          'id': 'lesson-drain-1',
          'section': 'drain',
          'minutes': 7,
          'source': 'IPC 2021 Chapter 7',
          'en': {
            'title': 'Drain lesson',
            'body': ['One.', 'Two.', 'Three.', 'Four.'],
            'points': ['A', 'B', 'C'],
          },
          'ar': {
            'title': 'درس الصرف',
            'body': ['واحد.', 'اثنان.', 'ثلاثة.', 'أربعة.'],
            'points': ['أ', 'ب', 'ج'],
          },
        },
      ],
    };
