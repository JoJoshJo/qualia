import '../features/book_club/data/book_club_models.dart';

const mockCurrentBook = Book(
  id: 'b-being-you',
  title: 'Being You',
  author: 'Anil Seth',
  description: 'A neuroscientist\'s case that the self is a kind of controlled '
      'hallucination, and what that means for how we live.',
  whereToGet: 'Any bookshop, library or audiobook app',
  coverStyle: 0,
);

const mockBooks = <Book>[
  mockCurrentBook,
  Book(
    id: 'b-siddhartha',
    title: 'Siddhartha',
    author: 'Hermann Hesse',
    description: 'A young man leaves everything behind to search for meaning.',
    whereToGet: 'Free as a public-domain ebook in many countries',
    coverStyle: 1,
  ),
  Book(
    id: 'b-the-book',
    title: 'The Book',
    author: 'Alan Watts',
    description: 'On the taboo against knowing who you are.',
    whereToGet: 'Any bookshop, library or audiobook app',
    coverStyle: 2,
  ),
  Book(
    id: 'b-meditations',
    title: 'Meditations',
    author: 'Marcus Aurelius',
    description: 'A Roman emperor\'s private notes on living well.',
    whereToGet: 'Free as a public-domain ebook',
    coverStyle: 3,
  ),
];

final mockThreads = <ClubThread>[
  ClubThread(
    id: 't-open',
    title: 'Open discussion',
    body: 'Anything goes: what you\'re reading, thinking about, or wondering. Be kind.',
    authorName: 'Stan',
    replyCount: 128,
    lastActivity: DateTime(2026, 12, 8, 9, 30),
    isPinned: true,
    isOpenDiscussion: true,
  ),
  ClubThread(
    id: 't-week-1',
    title: 'Week 1: chapters 1–4',
    body: 'Seth opens with the "real problem" of consciousness. Does his framing '
        'change how you think about your own experience?',
    authorName: 'Stan',
    replyCount: 34,
    lastActivity: DateTime(2026, 12, 7, 20, 15),
    isPinned: true,
    bookId: 'b-being-you',
  ),
  ClubThread(
    id: 't-welcome',
    title: 'Welcome to the book club',
    body: 'How it works: one book a month, chosen by vote. Admins post a thread '
        'each week; the open discussion is always there.',
    authorName: 'J',
    replyCount: 12,
    lastActivity: DateTime(2026, 12, 1, 12),
    isLocked: true,
  ),
];

final mockThreadPosts = <ThreadPost>[
  ThreadPost(
    id: 'p1',
    threadId: 't-week-1',
    authorName: 'Maya',
    body: 'The idea that perception is a "controlled hallucination" stuck with me all week.',
    postedAt: DateTime(2026, 12, 6, 18),
    likes: 9,
  ),
  ThreadPost(
    id: 'p2',
    threadId: 't-week-1',
    authorName: 'Daniel',
    body: 'I liked the distinction between the hard problem and the real problem. Felt practical.',
    postedAt: DateTime(2026, 12, 7, 8),
    likes: 5,
  ),
  ThreadPost(
    id: 'p3',
    threadId: 't-week-1',
    authorName: 'Stan',
    body: 'Great points. Next week we get into the self. Bring your questions.',
    postedAt: DateTime(2026, 12, 7, 20, 15),
    likes: 14,
  ),
  ThreadPost(
    id: 'p4',
    threadId: 't-open',
    authorName: 'Aisha',
    body: 'Started Siddhartha on the side. Anyone else read it?',
    postedAt: DateTime(2026, 12, 8, 9, 30),
    likes: 3,
  ),
];

BookPoll mockActivePoll() {
  final now = DateTime.now();
  final next = DateTime(now.year, now.month + 1);
  return BookPoll(
    id: 'poll-next',
    title: 'Pick next month\'s book',
    options: [mockBooks[1], mockBooks[2], mockBooks[3]],
    votes: const {'b-siddhartha': 18, 'b-the-book': 24, 'b-meditations': 11},
    closesAt: next.subtract(const Duration(days: 3)),
  );
}
