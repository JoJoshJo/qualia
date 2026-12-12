import '../features/book_club/data/book_club_models.dart';

// Fake members: plain first names, not real people. Stan is the host.
const mockStan = ClubMember(id: 'u-stan', name: 'Stan', isAdmin: true);
const mockMaya = ClubMember(id: 'u-maya', name: 'Maya');
const mockDaniel = ClubMember(id: 'u-daniel', name: 'Daniel');
const mockAisha = ClubMember(id: 'u-aisha', name: 'Aisha');
const mockTom = ClubMember(id: 'u-tom', name: 'Tom');
const mockPriya = ClubMember(id: 'u-priya', name: 'Priya');
const mockLeo = ClubMember(id: 'u-leo', name: 'Leo');

const mockMembers = [mockStan, mockMaya, mockDaniel, mockAisha, mockTom, mockPriya, mockLeo];

// Mock "Where to get it" links: search pages, nothing affiliate.
List<BookLink> _links(String q) => [
      BookLink('Bookshop', 'https://bookshop.org/search?keywords=$q'),
      BookLink('Library', 'https://search.worldcat.org/search?q=$q'),
      BookLink('Audiobook', 'https://libro.fm/search?q=$q'),
    ];

final mockCurrentBook = Book(
  id: 'b-being-you',
  title: 'Being You',
  author: 'Anil Seth',
  description: 'A neuroscientist\'s case that the self is a kind of controlled '
      'hallucination, and what that means for how we live.',
  whereToGet: 'Any bookshop, library or audiobook app',
  links: _links('being+you+anil+seth'),
  coverStyle: 0,
);

final mockBooks = <Book>[
  mockCurrentBook,
  Book(
    id: 'b-siddhartha',
    title: 'Siddhartha',
    author: 'Hermann Hesse',
    description: 'A young man leaves everything behind to search for meaning.',
    whereToGet: 'Free as a public-domain ebook in many countries',
    links: _links('siddhartha+hesse'),
    coverStyle: 1,
  ),
  Book(
    id: 'b-the-book',
    title: 'The Book',
    author: 'Alan Watts',
    description: 'On the taboo against knowing who you are.',
    whereToGet: 'Any bookshop, library or audiobook app',
    links: _links('the+book+alan+watts'),
    coverStyle: 2,
  ),
  Book(
    id: 'b-meditations',
    title: 'Meditations',
    author: 'Marcus Aurelius',
    description: 'A Roman emperor\'s private notes on living well.',
    whereToGet: 'Free as a public-domain ebook',
    links: _links('meditations+marcus+aurelius'),
    coverStyle: 3,
  ),
];

/// Chapters per week for this month's book.
const mockReadingWeeks = ['1–5', '6–10', '11–12', '13 + epilogue'];

final mockThreads = <ClubThread>[
  ClubThread(
    id: 't-open',
    title: 'Open discussion',
    body: 'Anything goes: what you\'re reading, thinking about, or wondering. '
        'Be kind, and mark spoilers.',
    author: mockStan,
    createdAt: DateTime(2026, 12, 1, 9),
    isPinned: true,
    isOpenDiscussion: true,
  ),
  ClubThread(
    id: 't-week-2',
    title: 'Week 2: chapters 6–10',
    body: 'This week Seth moves from perception of the world to perception of '
        'ourselves. Which idea landed for you, and which one didn\'t? '
        'Please mark anything past chapter 10 as a spoiler.',
    author: mockStan,
    createdAt: DateTime(2026, 12, 8, 8),
    bookId: 'b-being-you',
  ),
  ClubThread(
    id: 't-welcome',
    title: 'Welcome to the book club',
    body: 'How it works: one book a month, chosen by vote. Each week I post a '
        'thread for that week\'s chapters, and the open discussion is always '
        'there. Recommend books any time; I pick vote candidates from them.',
    author: mockStan,
    createdAt: DateTime(2026, 12, 1, 8),
    isPinned: true,
    isLocked: true,
  ),
];

ThreadPost _p(
  String id,
  String thread,
  ClubMember who,
  DateTime at,
  String body, {
  String? reply,
  int likes = 0,
  bool spoiler = false,
}) =>
    ThreadPost(
      id: id,
      threadId: thread,
      author: who,
      body: body,
      postedAt: at,
      parentId: reply,
      likes: likes,
      spoiler: spoiler,
    );

final mockThreadPosts = <ThreadPost>[
  // Open discussion.
  _p('o1', 't-open', mockAisha, DateTime(2026, 12, 8, 9, 30),
      'Started Siddhartha on the side. Anyone else read it? I keep stopping to underline things.',
      likes: 7),
  _p('o1-r1', 't-open', mockTom, DateTime(2026, 12, 8, 10, 2),
      'Read it years ago on holiday. The river chapters stayed with me.', reply: 'o1', likes: 2),
  _p('o1-r2', 't-open', mockMaya, DateTime(2026, 12, 8, 11, 15),
      'It\'s on the vote list for next month, so maybe we all will!', reply: 'o1', likes: 4),
  _p('o1-r3', 't-open', mockLeo, DateTime(2026, 12, 8, 12, 40),
      'It\'s short too. Good one for a busy month.', reply: 'o1', likes: 1),
  _p('o1-r4', 't-open', mockPriya, DateTime(2026, 12, 8, 18, 5),
      'I found the ending a bit neat, but I still think about it.', reply: 'o1'),
  _p('o1-r5', 't-open', mockDaniel, DateTime(2026, 12, 9, 7, 50),
      'Which translation are you reading? They feel quite different.', reply: 'o1', likes: 1),
  _p('o1-r6', 't-open', mockAisha, DateTime(2026, 12, 9, 8, 20),
      'The library one. No idea which translator, I\'ll check tonight.', reply: 'o1'),
  _p('o1-r7', 't-open', mockTom, DateTime(2026, 12, 9, 21, 10),
      'Voted for it, for what it\'s worth.', reply: 'o1', likes: 3),
  _p('o2', 't-open', mockLeo, DateTime(2026, 12, 9, 22, 30),
      'Does anyone else find it hard to read slowly? I race to the end of every chapter and then '
      'can\'t remember it.',
      likes: 6),
  _p('o2-r1', 't-open', mockPriya, DateTime(2026, 12, 10, 7, 45),
      'Same. I started writing one sentence in my notes after each chapter. It helps a lot.',
      reply: 'o2', likes: 5),
  _p('o3', 't-open', mockPriya, DateTime(2026, 12, 10, 19, 20),
      'Small win: read on the train instead of scrolling. Twenty minutes and I felt calmer all evening.',
      likes: 11),
  _p('o4', 't-open', mockDaniel, DateTime(2026, 12, 5, 13),
      'For anyone who likes this month\'s book: I\'ve put a couple of ideas in Recommend a book.',
      likes: 2),

  // Week 2.
  _p('w1', 't-week-2', mockMaya, DateTime(2026, 12, 9, 18),
      'The idea that we feel our bodies from the inside the same way we see the world, as a best '
      'guess, changed how I think about being anxious.',
      likes: 9),
  _p('w1-r1', 't-week-2', mockDaniel, DateTime(2026, 12, 9, 20, 30),
      'Yes! A racing heart and the story we tell about it. Very practical.', reply: 'w1', likes: 3),
  _p('w1-r2', 't-week-2', mockStan, DateTime(2026, 12, 10, 8),
      'Love this. Worth trying with the breathing exercises this week and noticing what changes.',
      reply: 'w1', likes: 6),
  _p('w2', 't-week-2', mockTom, DateTime(2026, 12, 10, 21),
      'I read ahead: the end of chapter 10 sets up the whole idea of the self as something we '
      'predict rather than something we have.',
      likes: 4, spoiler: true),
  _p('w3', 't-week-2', mockAisha, DateTime(2026, 12, 11, 7, 15),
      'Honestly the animal chapters lost me a bit. Anyone want to convince me?', likes: 1),

  // Welcome (locked).
  _p('l1', 't-welcome', mockMaya, DateTime(2026, 12, 1, 9, 30),
      'Thanks for setting this up, Stan. Excited to read along.', likes: 5),
  _p('l2', 't-welcome', mockLeo, DateTime(2026, 12, 1, 12),
      'Glad to be here. First book club since school!', likes: 3),
];

/// The open vote for next month; closes three days before the month ends.
BookPoll mockActivePoll(DateTime now) {
  final next = DateTime(now.year, now.month + 1);
  return BookPoll(
    id: 'poll-next',
    title: 'Pick next month\'s book',
    options: [mockBooks[1], mockBooks[2], mockBooks[3]],
    votes: const {'b-siddhartha': 18, 'b-the-book': 24, 'b-meditations': 11},
    closesAt: next.subtract(const Duration(days: 3)),
  );
}

/// Reports from other members, for the moderation queue (hours before now).
List<QueuedReport> mockReports(DateTime now) => [
      QueuedReport(
        id: 'rep-1',
        reporter: mockPriya,
        target: ReportTarget.post,
        targetId: 'o4',
        reason: ReportReason.spam,
        details: 'Feels like an advert.',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      QueuedReport(
        id: 'rep-2',
        reporter: mockMaya,
        target: ReportTarget.profile,
        targetId: 'u-leo',
        reason: ReportReason.harassment,
        details: 'Unkind replies to me in two threads.',
        createdAt: now.subtract(const Duration(hours: 14)),
      ),
      QueuedReport(
        id: 'rep-3',
        reporter: mockAisha,
        target: ReportTarget.post,
        targetId: 'o1-r7',
        reason: ReportReason.inappropriate,
        details: '',
        createdAt: now.subtract(const Duration(hours: 27)),
      ),
    ];

/// Book ideas members sent with "Recommend a book".
final mockRecommendations = <(String id, ClubMember from, BookRecommendation rec)>[
  ('rec-maya', mockMaya,
      BookRecommendation(title: 'Four Thousand Weeks', author: 'Oliver Burkeman',
          reason: 'Gentle and funny about time. Would pair well with the breathing.',
          createdAt: DateTime(2026, 12, 3, 20))),
  ('rec-tom', mockTom,
      BookRecommendation(title: 'The Untethered Soul', author: 'Michael A. Singer',
          reason: '', createdAt: DateTime(2026, 12, 6, 9))),
  ('rec-priya', mockPriya,
      BookRecommendation(title: 'Waking Up', author: 'Sam Harris',
          reason: 'Follows on nicely from Being You.', createdAt: DateTime(2026, 12, 9, 17))),
];
