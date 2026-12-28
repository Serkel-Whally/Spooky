import '../models/post.dart';

const mockPosts = <SpookyPost>[
  SpookyPost(
    id: 'p1', username: 'midnight.mind', handle: '@midnightmind',
    time: '12 min ago', topic: 'Late night thoughts', replies: 28,
    reactions: 142, avatar: 0,
    text: 'Some seasons are quiet because you are finally learning to hear yourself. Don’t rush the silence.',
  ),
  SpookyPost(
    id: 'p2', username: 'softchaos', handle: '@softchaos',
    time: '38 min ago', topic: 'Life', replies: 16,
    reactions: 89, avatar: 1,
    text: 'What is one tiny thing that made today better? Mine was taking the long way home with no music.',
  ),
  SpookyPost(
    id: 'p3', username: 'unknown soul', handle: '@unknownsoul',
    time: '1 hr ago', topic: 'Confessions', replies: 54,
    reactions: 231, isConfession: true, avatar: 2,
    text: 'I act like I have everything figured out, but most days I am just trying my best and hoping that is enough.',
  ),
  SpookyPost(
    id: 'p4', username: 'orbiting', handle: '@orbiting',
    time: '2 hrs ago', topic: 'Creativity', replies: 9,
    reactions: 67, avatar: 3,
    text: 'Reminder: you are allowed to start again, even if nobody understands why you stopped.',
  ),
];
