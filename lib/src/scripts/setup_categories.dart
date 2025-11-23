import 'package:cloud_firestore/cloud_firestore.dart';

/// Safe script that checks for duplicates before populating
class QuotePopulationScript {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> populateInitialData() async {
    print('Starting data population...');

    // Check if data already exists
    final existingCategories = await _firestore
        .collection('quote_categories')
        .limit(1)
        .get();

    if (existingCategories.docs.isNotEmpty) {
      print('⚠️ Categories already exist. Skipping population to avoid duplicates.');
      print('If you want to re-populate, delete existing data first.');
      return;
    }

    // Create categories first
    final categoryIds = await _createCategories();

    // Add quotes for each category
    await _createQuotes(categoryIds);

    print('✅ Data population completed!');
  }

  Future<Map<String, String>> _createCategories() async {
    print('Creating categories...');

    final categories = [
      {
        'name': 'Love',
        'iconName': 'favorite',
        'colorHex': 'FFF44336',
        'order': 0,
      },
      {
        'name': 'Motivation',
        'iconName': 'bolt',
        'colorHex': 'FFFF9800',
        'order': 1,
      },
      {
        'name': 'Wisdom',
        'iconName': 'lightbulb',
        'colorHex': 'FFFFC107',
        'order': 2,
      },
      {
        'name': 'Friendship',
        'iconName': 'people',
        'colorHex': 'FF2196F3',
        'order': 3,
      },
      {
        'name': 'Success',
        'iconName': 'auto_awesome',
        'colorHex': 'FF4CAF50',
        'order': 4,
      },
      {
        'name': 'Inspiration',
        'iconName': 'psychology',
        'colorHex': 'FF9C27B0',
        'order': 5,
      },
      {
        'name': 'Happiness',
        'iconName': 'sentiment_very_satisfied',
        'colorHex': 'FFFFEB3B',
        'order': 6,
      },
      {
        'name': 'Life Lessons',
        'iconName': 'school',
        'colorHex': 'FF00BCD4',
        'order': 7,
      },
    ];

    Map<String, String> categoryIds = {};

    for (var category in categories) {
      // Check if category already exists by name
      final existing = await _firestore
          .collection('quote_categories')
          .where('name', isEqualTo: category['name'])
          .limit(1)
          .get();

      String categoryId;
      if (existing.docs.isNotEmpty) {
        categoryId = existing.docs.first.id;
        print('Category already exists: ${category['name']}');
      } else {
        final docRef = await _firestore.collection('quote_categories').add({
          ...category,
          'isActive': true,
          'createdAt': Timestamp.now(),
        });
        categoryId = docRef.id;
        print('✅ Created category: ${category['name']}');
      }

      categoryIds[category['name'] as String] = categoryId;
    }

    return categoryIds;
  }

  Future<void> _createQuotes(Map<String, String> categoryIds) async {
    print('Creating quotes...');

    final quotes = {
      'Love': [
        {'text': 'Love is not about how many days, months, or years you have been together. Love is about how much you love each other every single day.', 'author': 'Unknown'},
        {'text': 'The best thing to hold onto in life is each other.', 'author': 'Audrey Hepburn'},
        {'text': 'Love recognizes no barriers. It jumps hurdles, leaps fences, penetrates walls to arrive at its destination full of hope.', 'author': 'Maya Angelou'},
        {'text': 'Being deeply loved by someone gives you strength, while loving someone deeply gives you courage.', 'author': 'Lao Tzu'},
        {'text': 'The greatest happiness of life is the conviction that we are loved; loved for ourselves, or rather, loved in spite of ourselves.', 'author': 'Victor Hugo'},
        {'text': 'Love is composed of a single soul inhabiting two bodies.', 'author': 'Aristotle'},
        {'text': 'Where there is love there is life.', 'author': 'Mahatma Gandhi'},
        {'text': 'You know you are in love when you cannot fall asleep because reality is finally better than your dreams.', 'author': 'Dr. Seuss'},
        {'text': 'Love is when the other person\'s happiness is more important than your own.', 'author': 'H. Jackson Brown Jr.'},
        {'text': 'The best love is the kind that awakens the soul and makes us reach for more.', 'author': 'Nicholas Sparks'},
      ],
      'Motivation': [
        {'text': 'The only way to do great work is to love what you do.', 'author': 'Steve Jobs'},
        {'text': 'Believe you can and you are halfway there.', 'author': 'Theodore Roosevelt'},
        {'text': 'Your limitation—it is only your imagination.', 'author': 'Unknown'},
        {'text': 'Great things never come from comfort zones.', 'author': 'Unknown'},
        {'text': 'Success is not final, failure is not fatal: it is the courage to continue that counts.', 'author': 'Winston Churchill'},
        {'text': 'Do not wait to strike till the iron is hot; but make it hot by striking.', 'author': 'William Butler Yeats'},
        {'text': 'The harder you work for something, the greater you will feel when you achieve it.', 'author': 'Unknown'},
        {'text': 'Dream bigger. Do bigger.', 'author': 'Unknown'},
        {'text': 'Do not stop when you are tired. Stop when you are done.', 'author': 'Unknown'},
        {'text': 'Wake up with determination. Go to bed with satisfaction.', 'author': 'Unknown'},
      ],
      'Wisdom': [
        {'text': 'The only true wisdom is in knowing you know nothing.', 'author': 'Socrates'},
        {'text': 'In the middle of difficulty lies opportunity.', 'author': 'Albert Einstein'},
        {'text': 'Turn your wounds into wisdom.', 'author': 'Oprah Winfrey'},
        {'text': 'The fool doth think he is wise, but the wise man knows himself to be a fool.', 'author': 'William Shakespeare'},
        {'text': 'It is the mark of an educated mind to be able to entertain a thought without accepting it.', 'author': 'Aristotle'},
        {'text': 'By three methods we may learn wisdom: First, by reflection, which is noblest; Second, by imitation, which is easiest; and third by experience, which is the bitterest.', 'author': 'Confucius'},
        {'text': 'Wisdom is not a product of schooling but of the lifelong attempt to acquire it.', 'author': 'Albert Einstein'},
        {'text': 'The wise man does not lay up his own treasures. The more he gives to others, the more he has for his own.', 'author': 'Lao Tzu'},
        {'text': 'Knowing yourself is the beginning of all wisdom.', 'author': 'Aristotle'},
        {'text': 'Wonder is the beginning of wisdom.', 'author': 'Socrates'},
      ],
      'Friendship': [
        {'text': 'A true friend is someone who is there for you when they would rather be anywhere else.', 'author': 'Len Wein'},
        {'text': 'Friendship is born at that moment when one person says to another: What! You too? I thought I was the only one.', 'author': 'C.S. Lewis'},
        {'text': 'A friend is one that knows you as you are, understands where you have been, accepts what you have become, and still, gently allows you to grow.', 'author': 'William Shakespeare'},
        {'text': 'True friendship comes when the silence between two people is comfortable.', 'author': 'David Tyson'},
        {'text': 'There is nothing better than a friend, unless it is a friend with chocolate.', 'author': 'Linda Grayson'},
        {'text': 'Friends are the family we choose for ourselves.', 'author': 'Edna Buchanan'},
        {'text': 'A single rose can be my garden... a single friend, my world.', 'author': 'Leo Buscaglia'},
        {'text': 'Friendship is the only cement that will ever hold the world together.', 'author': 'Woodrow Wilson'},
        {'text': 'A real friend is one who walks in when the rest of the world walks out.', 'author': 'Walter Winchell'},
        {'text': 'Friends show their love in times of trouble, not in happiness.', 'author': 'Euripides'},
      ],
      'Success': [
        {'text': 'Success is not the key to happiness. Happiness is the key to success.', 'author': 'Albert Schweitzer'},
        {'text': 'Success usually comes to those who are too busy to be looking for it.', 'author': 'Henry David Thoreau'},
        {'text': 'The way to get started is to quit talking and begin doing.', 'author': 'Walt Disney'},
        {'text': 'Success is walking from failure to failure with no loss of enthusiasm.', 'author': 'Winston Churchill'},
        {'text': 'I find that the harder I work, the more luck I seem to have.', 'author': 'Thomas Jefferson'},
        {'text': 'The secret of success is to do the common thing uncommonly well.', 'author': 'John D. Rockefeller Jr.'},
        {'text': 'Success is not how high you have climbed, but how you make a positive difference to the world.', 'author': 'Roy T. Bennett'},
        {'text': 'Try not to become a man of success. Rather become a man of value.', 'author': 'Albert Einstein'},
        {'text': 'Success is not in what you have, but who you are.', 'author': 'Bo Bennett'},
        {'text': 'The road to success and the road to failure are almost exactly the same.', 'author': 'Colin R. Davis'},
      ],
      'Inspiration': [
        {'text': 'The best time to plant a tree was 20 years ago. The second best time is now.', 'author': 'Chinese Proverb'},
        {'text': 'Your life does not get better by chance, it gets better by change.', 'author': 'Jim Rohn'},
        {'text': 'Everything you can imagine is real.', 'author': 'Pablo Picasso'},
        {'text': 'Do what you can with all you have, wherever you are.', 'author': 'Theodore Roosevelt'},
        {'text': 'It is never too late to be what you might have been.', 'author': 'George Eliot'},
        {'text': 'You are never too old to set another goal or to dream a new dream.', 'author': 'C.S. Lewis'},
        {'text': 'If you can dream it, you can do it.', 'author': 'Walt Disney'},
        {'text': 'Start where you are. Use what you have. Do what you can.', 'author': 'Arthur Ashe'},
        {'text': 'Believe in yourself. You are braver than you think, more talented than you know, and capable of more than you imagine.', 'author': 'Roy T. Bennett'},
        {'text': 'The future belongs to those who believe in the beauty of their dreams.', 'author': 'Eleanor Roosevelt'},
      ],
      'Happiness': [
        {'text': 'Happiness is not something ready made. It comes from your own actions.', 'author': 'Dalai Lama'},
        {'text': 'For every minute you are angry you lose sixty seconds of happiness.', 'author': 'Ralph Waldo Emerson'},
        {'text': 'Happiness is when what you think, what you say, and what you do are in harmony.', 'author': 'Mahatma Gandhi'},
        {'text': 'Count your age by friends, not years. Count your life by smiles, not tears.', 'author': 'John Lennon'},
        {'text': 'The purpose of our lives is to be happy.', 'author': 'Dalai Lama'},
        {'text': 'Happiness depends upon ourselves.', 'author': 'Aristotle'},
        {'text': 'Be happy for this moment. This moment is your life.', 'author': 'Omar Khayyam'},
        {'text': 'The greatest happiness you can have is knowing that you do not necessarily require happiness.', 'author': 'William Saroyan'},
        {'text': 'Happiness is not a goal; it is a by-product.', 'author': 'Eleanor Roosevelt'},
        {'text': 'The most important thing is to enjoy your life, to be happy, it is all that matters.', 'author': 'Audrey Hepburn'},
      ],
      'Life Lessons': [
        {'text': 'Life is 10% what happens to you and 90% how you react to it.', 'author': 'Charles R. Swindoll'},
        {'text': 'The biggest adventure you can take is to live the life of your dreams.', 'author': 'Oprah Winfrey'},
        {'text': 'Life is really simple, but we insist on making it complicated.', 'author': 'Confucius'},
        {'text': 'In the end, it is not the years in your life that count. It is the life in your years.', 'author': 'Abraham Lincoln'},
        {'text': 'Life is what happens when you are busy making other plans.', 'author': 'John Lennon'},
        {'text': 'The purpose of life is not to be happy. It is to be useful, to be honorable, to be compassionate, to have it make some difference that you have lived and lived well.', 'author': 'Ralph Waldo Emerson'},
        {'text': 'Good friends, good books, and a sleepy conscience: this is the ideal life.', 'author': 'Mark Twain'},
        {'text': 'Life is a succession of lessons which must be lived to be understood.', 'author': 'Helen Keller'},
        {'text': 'Life is either a daring adventure or nothing at all.', 'author': 'Helen Keller'},
        {'text': 'The unexamined life is not worth living.', 'author': 'Socrates'},
      ],
    };

    int totalAdded = 0;
    int totalSkipped = 0;

    for (var entry in quotes.entries) {
      final categoryName = entry.key;
      final categoryId = categoryIds[categoryName];

      if (categoryId == null) {
        print('⚠️ Warning: Category ID not found for $categoryName');
        continue;
      }

      for (var quote in entry.value) {
        // Check for duplicate quote text
        final existing = await _firestore
            .collection('quotes')
            .where('text', isEqualTo: quote['text'])
            .limit(1)
            .get();

        if (existing.docs.isEmpty) {
          await _firestore.collection('quotes').add({
            'text': quote['text'],
            'author': quote['author'],
            'categoryId': categoryId,
            'isActive': true,
            'createdAt': Timestamp.now(),
          });
          totalAdded++;
        } else {
          totalSkipped++;
        }
      }

      print('Category $categoryName: Added new quotes');
    }

    print('📊 Summary: $totalAdded quotes added, $totalSkipped duplicates skipped');
  }
}