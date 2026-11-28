import 'application_model.dart';

/// One step of the preparation checklist.
class PrepItem {
  const PrepItem(this.id, this.text);

  /// Stable id, saved on the phone when ticked.
  final String id;
  final String text;
}

/// A group of checklist items for one moment ("3 days before" ...).
class PrepStage {
  const PrepStage(this.title, this.items);

  final String title;
  final List<PrepItem> items;
}

/// A question with a hint on how to answer it.
class PrepQuestion {
  const PrepQuestion(this.question, this.tip);

  final String question;
  final String tip;
}

/// Builds interview preparation for ONE job: technical questions for each
/// required skill, questions for the kind of role, HR questions, questions to
/// ask the employer and a checklist that fits the interview type.
///
/// Everything is made in the app from the job's skills and title, so it
/// works offline and costs nothing.
abstract final class InterviewGuide {
  // ---- Technical questions per skill ----

  static const _skillQuestions = <String, List<String>>{
    'flutter': [
      'What is the difference between a StatelessWidget and a StatefulWidget?',
      'How do you manage state in a Flutter app, and why did you choose that way?',
      'What does the BuildContext do, and what are keys used for?',
    ],
    'dart': [
      'What are Future, async and await, and how is a Stream different?',
      'What is null safety? Explain ?, ! and late.',
      'What is the difference between final and const?',
    ],
    'firebase': [
      'How does Firebase Authentication keep a user signed in?',
      'How is Firestore data organised, and how do you secure it with rules?',
      'What is the difference between get() and snapshots() in Firestore?',
    ],
    'react': [
      'What are props and state, and how do they differ?',
      'Explain useEffect and when it runs.',
      'What is the virtual DOM and why is it useful?',
    ],
    'node.js': [
      'What is the event loop in Node.js?',
      'How do you handle errors in async code (promises, async/await)?',
      'What is middleware in Express?',
    ],
    'javascript': [
      'What is the difference between var, let and const?',
      'Explain closures with a small example.',
      'What is the difference between == and ===?',
    ],
    'typescript': [
      'Why use TypeScript instead of plain JavaScript?',
      'What is the difference between an interface and a type?',
      'What are generics? Give an example.',
    ],
    'python': [
      'What is the difference between a list and a tuple?',
      'What are decorators?',
      'How do you handle exceptions in Python?',
    ],
    'java': [
      'Explain the four pillars of OOP with Java examples.',
      'What is the difference between an abstract class and an interface?',
      'How does garbage collection work in Java?',
    ],
    'sql': [
      'What is the difference between INNER JOIN and LEFT JOIN?',
      'What are primary keys, foreign keys and indexes?',
      'Write a query to find the second highest salary.',
    ],
    'rest apis': [
      'What do GET, POST, PUT and DELETE do?',
      'What do the status codes 200, 201, 400, 401, 404 and 500 mean?',
      'How do you secure an API (tokens, HTTPS)?',
    ],
    'git': [
      'What is the difference between merge and rebase?',
      'How do you fix a merge conflict?',
      'What is a pull request, and how do you review one?',
    ],
    'docker': [
      'What is the difference between an image and a container?',
      'What goes in a Dockerfile?',
      'Why use docker-compose?',
    ],
    'aws': [
      'Which AWS services have you used (EC2, S3, Lambda) and for what?',
      'What is the difference between EC2 and Lambda?',
      'How do you keep AWS keys safe?',
    ],
    'figma': [
      'Walk us through your design process from brief to hand-off.',
      'How do you use components and auto layout in Figma?',
      'How do you make a design accessible?',
    ],
    'html & css': [
      'What is the box model?',
      'Flexbox or Grid: when do you use which?',
      'How do you make a page responsive?',
    ],
  };

  /// Questions for one skill. Unknown skills get general questions.
  static List<String> questionsFor(String skill) =>
      _skillQuestions[skill.toLowerCase()] ??
      [
        'How have you used $skill in a project? What was the result?',
        'What is the hardest problem you solved with $skill?',
        'How would you explain $skill to someone new?',
      ];

  /// A short tip for a skill the person does not have yet.
  static String learnTip(String skill) =>
      'You do not list $skill yet. Learn the basics before the interview: '
      'one short tutorial and one small practice task. Be honest if asked, '
      'and say how you are learning it.';

  // ---- Questions for the kind of role ----

  static List<PrepQuestion> roleQuestions(String jobTitle) {
    final t = jobTitle.toLowerCase();
    if (_any(t, ['developer', 'engineer', 'programmer', 'flutter', 'android', 'ios', 'web', 'backend', 'frontend', 'full stack', 'full-stack', 'software'])) {
      return const [
        PrepQuestion('Walk us through a project you built.',
            'Problem, your part, the tech you chose and why, the result.'),
        PrepQuestion('How do you debug a bug you cannot reproduce?',
            'Logs, smaller test cases, checking recent changes, asking for steps.'),
        PrepQuestion('How do you write code others can maintain?',
            'Clear names, small functions, comments where needed, reviews, tests.'),
        PrepQuestion('Be ready for a live coding task.',
            'Think out loud, start simple, test with an example, then improve.'),
      ];
    }
    if (_any(t, ['design', 'ui', 'ux', 'graphic'])) {
      return const [
        PrepQuestion('Show us your portfolio and explain one case study.',
            'Problem, research, sketches, final design, what changed after testing.'),
        PrepQuestion('How do you handle feedback you disagree with?',
            'Listen, ask why, test both options with users, decide on evidence.'),
        PrepQuestion('How do you work with developers?',
            'Clear hand-off files, design system, available for questions.'),
      ];
    }
    if (_any(t, ['data', 'analyst', 'analytics', 'machine learning', 'ml', 'ai'])) {
      return const [
        PrepQuestion('Tell us about a dataset you cleaned and analysed.',
            'Source, problems found, how you fixed them, the insight.'),
        PrepQuestion('How do you explain results to people who are not technical?',
            'One clear chart, the main number, what to do next.'),
        PrepQuestion('How do you check that your numbers are right?',
            'Cross-check totals, sample rows, compare with another source.'),
      ];
    }
    if (_any(t, ['market', 'sales', 'social', 'content', 'seo', 'business'])) {
      return const [
        PrepQuestion('Tell us about a campaign or result you are proud of.',
            'Goal, what you did, numbers before and after.'),
        PrepQuestion('How would you reach our target customers?',
            'Research the company first; name 2 channels and why.'),
        PrepQuestion('Which numbers do you track to know it works?',
            'Reach, clicks, conversion, cost per lead, return.'),
      ];
    }
    return const [
      PrepQuestion('Why do you want this role?',
          'Link your skills and goals to what the job asks for.'),
      PrepQuestion('Tell us about a task you did well under pressure.',
          'Use STAR: Situation, Task, Action, Result.'),
      PrepQuestion('How do you organise your work?',
          'A list, priorities, deadlines, asking early when blocked.'),
    ];
  }

  static bool _any(String text, List<String> words) =>
      words.any((w) => text.contains(w));

  // ---- Common HR questions ----

  static const hrQuestions = [
    PrepQuestion('Tell me about yourself.',
        'About 1 minute: your studies, 1-2 projects that fit this job, why you applied.'),
    PrepQuestion('Why do you want to work here?',
        'Mention something real about the company: product, clients, values.'),
    PrepQuestion('What are your strengths and weaknesses?',
        'One strength with an example; one weakness and how you are improving it.'),
    PrepQuestion('Tell us about a time you worked in a team.',
        'STAR method: Situation, Task, Action, Result. Say what YOU did.'),
    PrepQuestion('Where do you see yourself in 3 years?',
        'Growing in this field, taking more responsibility.'),
    PrepQuestion('What salary do you expect?',
        'Research the market range first; give a range, stay flexible.'),
  ];

  // ---- Questions to ask them ----

  static const askThem = [
    'What does a normal day look like in this role?',
    'How will my performance be measured in the first 3 months?',
    'Who will I work with most closely?',
    'What are the next steps after this interview?',
  ];

  // ---- Checklist ----

  static List<PrepStage> checklist(ApplicationModel app, {required bool hasCv}) {
    final mode = app.interviewMode.toLowerCase();
    final online = mode == 'online';
    final phone = mode == 'phone';

    return [
      PrepStage('As soon as possible', [
        const PrepItem('confirm', 'Confirm that you will attend (button above)'),
        PrepItem('research', 'Read about ${app.company}: website, products, LinkedIn page'),
        const PrepItem('job', 'Read the job description again and note the main skills'),
        if (hasCv) const PrepItem('cv', 'Re-read your CV: be ready to explain every line'),
      ]),
      const PrepStage('2-3 days before', [
        PrepItem('skills', 'Practise the technical questions below, out loud'),
        PrepItem('missing', 'Learn the basics of any missing skill'),
        PrepItem('intro', 'Prepare a 1-minute "tell me about yourself"'),
        PrepItem('stories', 'Prepare 2 project stories with the STAR method'),
      ]),
      PrepStage('The day before', [
        if (online) ...const [
          PrepItem('tech', 'Test camera, mic, internet and the meeting app'),
          PrepItem('room', 'Pick a quiet, well-lit place with a plain background'),
        ] else if (phone) ...const [
          PrepItem('charge', 'Charge your phone and check signal in a quiet room'),
        ] else ...const [
          PrepItem('route', 'Check the route and travel time to the office'),
          PrepItem('print', 'Print 2 copies of your CV'),
        ],
        const PrepItem('clothes', 'Choose neat, formal clothes'),
        const PrepItem('questions', 'Write 2-3 questions to ask them'),
        const PrepItem('sleep', 'Sleep well'),
      ]),
      PrepStage('Interview day', [
        if (online)
          const PrepItem('join', 'Join the link 5 minutes early')
        else if (phone)
          const PrepItem('ready', 'Be ready 5 minutes early with your CV in front of you')
        else
          const PrepItem('arrive', 'Arrive 10-15 minutes early'),
        const PrepItem('listen', 'Listen fully, then answer; it is fine to think for a moment'),
        const PrepItem('thanks', 'Thank them at the end and ask about next steps'),
      ]),
    ];
  }
}
