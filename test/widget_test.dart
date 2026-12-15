// Small tests for code that does not need Firebase.
// Run them with:  flutter test
import 'package:campus_decoded/models/comment_model.dart';
import 'package:campus_decoded/models/course_group_model.dart';
import 'package:campus_decoded/models/course_model.dart';
import 'package:campus_decoded/models/post_tag_model.dart';
import 'package:campus_decoded/models/notice_model.dart';
import 'package:campus_decoded/models/post_model.dart';
import 'package:campus_decoded/models/rating_details_model.dart';
import 'package:campus_decoded/models/report_model.dart';
import 'package:campus_decoded/models/review_model.dart';
import 'package:campus_decoded/models/teacher_model.dart';
import 'package:campus_decoded/models/vote_model.dart';
import 'package:campus_decoded/utils/rating_utils.dart';
import 'package:campus_decoded/utils/validators.dart';
import 'package:campus_decoded/views/widgets/comment_tile.dart';
import 'package:campus_decoded/views/widgets/admin_report_card.dart';
import 'package:campus_decoded/views/widgets/feed_actions.dart';
import 'package:campus_decoded/views/widgets/post_card.dart';
import 'package:campus_decoded/views/widgets/profile_action_bar.dart';
import 'package:campus_decoded/views/widgets/rating_sheet.dart';
import 'package:campus_decoded/views/widgets/rating_factors_card.dart';
import 'package:campus_decoded/views/widgets/report_sheet.dart';
import 'package:campus_decoded/views/widgets/reviews_section.dart';
import 'package:campus_decoded/views/widgets/tag_chip.dart';
import 'package:campus_decoded/views/widgets/vote_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TeacherModel teacher(String name) => TeacherModel(
  id: 'x',
  name: name,
  avgRating: 0,
  ratingCount: 0,
  courseNames: const [],
);

CourseModel offering(
  String teacherId,
  String type,
  List<String> programs,
  int? hours,
) => CourseModel(
  id: 'c_$teacherId',
  name: 'Web Technologies',
  teacherId: teacherId,
  teacherName: teacherId,
  avgRating: 0,
  ratingCount: 0,
  type: type,
  programs: programs,
  estimatedCreditHours: hours,
);

void main() {
  group('Validators', () {
    test('only university emails can register', () {
      expect(
        Validators.isUniversityEmail('fa22-bcs-001@students.cuisahiwal.edu.pk'),
        isTrue,
      );
      expect(
        Validators.isUniversityEmail('ALI@Students.CUISahiwal.edu.pk'),
        isTrue,
      );
      expect(Validators.isUniversityEmail('ali@gmail.com'), isFalse);
      expect(
        Validators.isUniversityEmail('@students.cuisahiwal.edu.pk'),
        isFalse,
      );
    });

    test('posts need at least 5 characters', () {
      expect(Validators.postContent('   '), isNotNull);
      expect(Validators.postContent('abcd'), isNotNull);
      expect(Validators.postContent('abcde'), isNull);
    });
  });

  group('TeacherModel.initials', () {
    test('skips titles like Dr. and Mr.', () {
      expect(teacher('Dr. Muhammad Farhan').initials, 'MF');
      expect(teacher('Mr. Usman Ali').initials, 'UA');
      expect(teacher('Engr. Sohaib').initials, 'S');
      expect(teacher('Hassan Iqbal').initials, 'HI');
    });
  });

  group('CourseModel', () {
    test('fromMap reads the CSV fields and works out the average', () {
      final course = CourseModel.fromMap(
        {
          'id': 'c1',
          'name': 'Operating Systems',
          'teacherId': 't1',
          'type': 'Theory & Lab',
          'programs': ['BCS'],
          'semesters': [5],
          'estimatedCreditHours': 3,
        },
        teacherName: 'Ms. Huma Nisar',
        ratings: [4.0, 5.0],
      );
      expect(course.avgRating, 4.5);
      expect(course.ratingCount, 2);
      expect(course.details, 'BCS · Semester 5 · Est. 3 credit hours');
    });

    test('old demo courses without CSV fields still work', () {
      final course = CourseModel.fromMap({
        'id': 'course_2',
        'name': 'OOP Lab',
        'teacherId': 'teacher_2',
      }, teacherName: 'Mr. Usman Ali');
      expect(course.typeLabel, 'Lab');
      expect(course.details, '');
      expect(course.avgRating, 0);
    });
  });

  group('CourseGroupModel', () {
    test('combines the teachers of one course', () {
      final group = CourseGroupModel(
        name: 'Web Technologies',
        offerings: [
          offering('t1', 'Theory & Lab', ['BCS'], 3),
          offering('t2', 'Lab', ['BCS'], 1),
          offering('t3', 'Theory & Lab', ['BSE', 'BCS'], 3),
        ],
        avgRating: 0,
        ratingCount: 0,
      );
      expect(group.instructorCount, 3);
      expect(group.programs, ['BCS', 'BSE']);
      expect(group.typeLabel, 'Theory & Lab');
      expect(group.estimatedCreditHours, 3);
    });

    test('a lab-only course is labelled Lab', () {
      final group = CourseGroupModel(
        name: 'X',
        offerings: [
          offering('t1', 'Lab', ['BCS'], 1),
        ],
        avgRating: 0,
        ratingCount: 0,
      );
      expect(group.typeLabel, 'Lab');
    });
  });

  group('Rating helpers', () {
    test('average is 0 with no ratings', () {
      expect(averageRating([]), 0);
      expect(averageRating([4, 5, 3]), 4);
    });

    test('stars are counted with half ratings rounded up', () {
      // index 0 = 5 stars ... index 4 = 1 star
      expect(countStars([5, 4.5, 3.5, 1, 0.5]), [2, 1, 0, 0, 2]);
    });

    test('ratings text', () {
      expect(ratingsText(0), 'No ratings yet');
      expect(ratingsText(1), '1 rating');
      expect(ratingsText(7), '7 ratings');
    });
  });

  group('PostTagModel', () {
    test('an empty tag adds no fields to the post', () {
      const tag = PostTagModel();
      expect(tag.isEmpty, isTrue);
      expect(tag.toMap(), isEmpty);
    });

    test('teacher and course are saved and read back', () {
      const tag = PostTagModel(
        teacherId: 't_ali',
        teacherName: 'Dr. Ali',
        courseName: 'Web Technologies',
      );
      expect(tag.label, 'Dr. Ali · Web Technologies');
      final back = PostTagModel.fromMap(tag.toMap());
      expect(back.teacherId, 't_ali');
      expect(back.courseName, 'Web Technologies');
    });

    test('old posts without tag fields have an empty tag', () {
      final tag = PostTagModel.fromMap({'content': 'hello', 'userId': 'x'});
      expect(tag.isEmpty, isTrue);
    });
  });

  testWidgets('a long tag fits on a 360px wide screen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              TagChip(
                icon: Icons.menu_book_outlined,
                label:
                    'Introduction to Information and Communication '
                    'Technologies Lab (a very long course name)',
                onRemove: () {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull); // no overflow error
  });

  group('Comments', () {
    CommentModel comment(String id, int minute, {String? parentId}) {
      return CommentModel(
        id: id,
        userId: 'u_$id',
        anonymousId: 'Anon$id',
        content: 'text $id',
        createdAt: DateTime(2026, 1, 1, 10, minute),
        parentId: parentId,
      );
    }

    test('replies are grouped under their comment, oldest first', () {
      final threads = CommentThread.build([
        comment('a', 1),
        comment('b', 2),
        comment('r1', 3, parentId: 'a'),
        comment('r2', 4, parentId: 'a'),
      ]);
      expect(threads.map((t) => t.id), ['a', 'b']);
      expect(threads[0].replies.map((r) => r.id), ['r1', 'r2']);
      expect(threads[1].replies, isEmpty);
    });

    test('replies of a deleted comment are kept under a placeholder', () {
      final threads = CommentThread.build([
        comment('b', 5),
        comment('r1', 3, parentId: 'gone'),
      ]);
      expect(threads.first.id, 'gone');
      expect(threads.first.comment, isNull);
      expect(threads.first.replies.single.id, 'r1');
    });

    test('comment text must not be empty or longer than 1000', () {
      expect(Validators.commentContent('   '), isNotNull);
      expect(Validators.commentContent('Nice!'), isNull);
      expect(Validators.commentContent('a' * 1001), isNotNull);
    });
  });

  testWidgets('a comment fits on a 360px wide screen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommentTile(
            comment: CommentModel(
              id: 'c1',
              userId: 'u1',
              anonymousId: 'VeryLongAnonymousStudentName12345',
              content: 'A reply',
              createdAt: DateTime.now(),
              parentId: 'p1',
            ),
            isMine: true,
            isPostAuthor: true,
            onReply: () {},
            onDelete: () {},
            // big numbers, to check the row still fits
            votes: const VoteSummary(
              agreeCount: 1234,
              disagreeCount: 567,
              myVote: VoteSummary.agree,
            ),
            onVote: (_) {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull); // no overflow error
    expect(find.text('OP'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
  });

  group('VoteSummary', () {
    test('counts the votes and finds mine', () {
      final votes = VoteSummary.fromVotes({
        'me': 'agree',
        'u2': 'agree',
        'u3': 'disagree',
      }, 'me');
      expect(votes.agreeCount, 2);
      expect(votes.disagreeCount, 1);
      expect(votes.myVote, VoteSummary.agree);
    });

    test('tapping a button adds my vote', () {
      final votes = const VoteSummary(agreeCount: 3).tap(VoteSummary.agree);
      expect(votes.agreeCount, 4);
      expect(votes.myVote, VoteSummary.agree);
    });

    test('tapping the same button again removes my vote', () {
      final votes = const VoteSummary(
        agreeCount: 4,
        myVote: VoteSummary.agree,
      ).tap(VoteSummary.agree);
      expect(votes.agreeCount, 3);
      expect(votes.myVote, isNull);
    });

    test('tapping the other button switches my vote', () {
      final votes = const VoteSummary(
        agreeCount: 4,
        disagreeCount: 1,
        myVote: VoteSummary.agree,
      ).tap(VoteSummary.disagree);
      expect(votes.agreeCount, 3);
      expect(votes.disagreeCount, 2);
      expect(votes.myVote, VoteSummary.disagree);
    });
  });

  testWidgets('a reply with votes fits at its real width with big text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: Scaffold(
            // 20 list padding on each side + 24 for the reply indent
            body: Padding(
              padding: const EdgeInsets.fromLTRB(44, 0, 20, 0),
              child: CommentTile(
                comment: CommentModel(
                  id: 'c1',
                  userId: 'u1',
                  anonymousId: 'Anon',
                  content: 'A reply',
                  createdAt: DateTime.now(),
                  parentId: 'p1',
                ),
                isMine: true,
                isPostAuthor: false,
                onReply: () {},
                onDelete: () {},
                votes: const VoteSummary(agreeCount: 999, disagreeCount: 999),
                onVote: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull); // no overflow error
  });

  testWidgets('the post vote bar fits on a 360px screen with big text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: Scaffold(
            // list padding (20 + 20) + post card padding (16 + 8)
            body: Padding(
              padding: const EdgeInsets.fromLTRB(36, 0, 28, 0),
              child: VoteBar(
                votes: const VoteSummary(agreeCount: 1234, disagreeCount: 1234),
                onVote: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull); // no overflow error
  });

  group('RatingSheet', () {
    // Opens the sheet from a button and remembers what it returns
    Future<RatingResult? Function()> openSheet(
      WidgetTester tester,
      List<RatingTarget> targets,
    ) async {
      RatingResult? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showModalBottomSheet<RatingResult>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => RatingSheet(
                    title: 'Rate',
                    kind: RatingKind.teacher,
                    pickLabel: 'Which teacher?',
                    targets: targets,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      return () => result;
    }

    testWidgets('save is disabled until a star is tapped', (tester) async {
      final result = await openSheet(tester, [
        const RatingTarget(id: 't1', title: 'Dr. Ali'),
      ]);
      await tester.pump();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final save = find.widgetWithText(ElevatedButton, 'Post Review');
      expect(tester.widget<ElevatedButton>(save).onPressed, isNull);

      await tester.tap(find.byTooltip('4 stars'));
      await tester.pump();
      expect(find.text('Very good'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '  Clear lectures.  ');
      await tester.pump();
      await tester.ensureVisible(find.text('Very strict'));
      await tester.tap(find.text('Very strict'));
      await tester.ensureVisible(find.text('80-89'));
      await tester.tap(find.text('80-89'));
      await tester.ensureVisible(find.text('Yes'));
      await tester.tap(find.text('Yes'));
      await tester.pump();
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();

      final saved = result();
      expect(saved?.targetId, 't1');
      expect(saved?.stars, 4);
      expect(saved?.review, 'Clear lectures.'); // trimmed
      expect(saved?.details.levels, {'strictness': 5});
      expect(saved?.details.marks, '80-89');
      expect(saved?.details.recommend, isTrue);
    });

    testWidgets('a course with several teachers asks which one first', (
      tester,
    ) async {
      final result = await openSheet(tester, [
        const RatingTarget(id: 'c1', title: 'Dr. Ali'),
        const RatingTarget(id: 'c2', title: 'Ms. Sara', myRating: 3),
      ]);
      await tester.pump();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('1 star'), findsNothing); // no stars yet
      await tester.tap(find.text('Ms. Sara'));
      await tester.pump();
      expect(find.text('Update Review'), findsOneWidget); // she rated before

      await tester.ensureVisible(find.text('Remove my rating and review'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove my rating and review'));
      await tester.pumpAndSettle();
      final removed = result();
      expect(removed?.targetId, 'c2');
      expect(removed?.stars, isNull);
    });
  });

  testWidgets('the profile buttons fit on a 360px screen with big text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: Scaffold(
            bottomNavigationBar: ProfileActionBar(
              rateLabel: 'You: 5★',
              onRate: () {},
              onAsk: () {},
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull); // no overflow error
  });

  testWidgets('feed buttons send agree / disagree and fit with big text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: Scaffold(
            // feed padding (20 + 20) + post card padding (16 + 8)
            body: Padding(
              padding: const EdgeInsets.fromLTRB(36, 0, 28, 0),
              child: FeedActions(
                votes: const VoteSummary(
                  agreeCount: 1234,
                  disagreeCount: 567,
                  myVote: VoteSummary.agree,
                ),
                onVote: tapped.add,
                commentCount: 9999,
                onComments: () => opened++,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull); // no overflow error

    await tester.tap(find.byIcon(Icons.thumb_up)); // filled: my vote
    await tester.tap(find.byIcon(Icons.thumb_down_outlined));
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    expect(tapped, [VoteSummary.agree, VoteSummary.disagree]);
    expect(opened, 1);
  });

  group('Reviews', () {
    ReviewModel review(String id, String text, int day) => ReviewModel(
      id: id,
      userId: 'u_$id',
      anonymousId: 'Student-$id',
      rating: 4,
      review: text,
      updatedAt: DateTime(2026, 1, day),
    );

    test('only reviews with text are listed, newest first', () {
      final list = ReviewModel.writtenReviews([
        review('a', 'Good teacher', 1),
        review('b', '   ', 5), // stars only
        review('c', 'Hard exams', 3),
      ]);
      expect(list.map((r) => r.id), ['c', 'a']);
    });

    test('review text is optional but not too short or too long', () {
      expect(Validators.reviewText(''), isNull);
      expect(Validators.reviewText('ok'), isNotNull);
      expect(Validators.reviewText('Clear lectures'), isNull);
      expect(Validators.reviewText('a' * 1001), isNotNull);
    });

    testWidgets('reviews fit on a 360px screen with big text', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                child: ReviewsSection(
                  reviews: [
                    review('me', 'Explains every topic with examples.', 2),
                    review('x', 'Strict about attendance.', 1),
                  ],
                  userId: 'u_me',
                  emptyText: 'No reviews yet',
                  chipOf: (_) => 'Dr. Muhammad Abdullah Khan Niazi',
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Student-me'), findsOneWidget);
      expect(find.text('You'), findsOneWidget); // my own review
      expect(find.text('Explains every topic with examples.'), findsOneWidget);
      expect(tester.takeException(), isNull); // no overflow error
    });
  });

  group('Rating answers', () {
    const answers = [
      RatingDetails(
        levels: {'strictness': 4, 'workload': 5},
        marks: '80-89',
        recommend: true,
      ),
      RatingDetails(levels: {'strictness': 3}, marks: '70-79'),
      RatingDetails(marks: '80-89', recommend: false),
      RatingDetails(), // stars only
    ];

    test('averages only count the students who answered', () {
      expect(averageLevel(answers, 'strictness'), 3.5);
      expect(averageLevel(answers, 'workload'), 5);
      expect(averageLevel(answers, 'clarity'), isNull);
      expect(mostCommonMarks(answers), '80-89');
      expect(marksAnswerCount(answers), 3);
      expect(recommendPercent(answers), 50);
      expect(recommendPercent(const [RatingDetails()]), isNull);
    });

    test('answers are read back from a Firestore map', () {
      final details = RatingDetails.fromMap({
        'rating': 4,
        'strictness': 4,
        'workload': 9, // out of range: skipped
        'marks': '80-89',
        'recommend': true,
      });
      expect(details.levels, {'strictness': 4});
      expect(details.toMap(), {
        'strictness': 4,
        'marks': '80-89',
        'recommend': true,
      });
      expect(RatingDetails.fromMap({'marks': 'A+'}).isEmpty, isTrue);
    });

    test('a review with answers but no text is listed', () {
      final list = ReviewModel.writtenReviews([
        ReviewModel(id: 'a', userId: 'u', rating: 4),
        ReviewModel(
          id: 'b',
          userId: 'u',
          rating: 4,
          teacherId: 't1',
          details: const RatingDetails(marks: '90+'),
        ),
      ]);
      expect(list.map((r) => r.id), ['b']);
    });

    testWidgets('summary and answer chips fit on 360px with big text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 900),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const RatingFactorsCard(
                      kind: RatingKind.teacher,
                      details: answers,
                    ),
                    ReviewsSection(
                      reviews: [
                        ReviewModel(
                          id: 'b',
                          userId: 'u',
                          anonymousId: 'Student-b',
                          rating: 4,
                          teacherId: 't1',
                          details: answers.first,
                        ),
                      ],
                      userId: 'me',
                      emptyText: '',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('What students say'), findsOneWidget);
      expect(find.text('Strict · 3.5'), findsOneWidget); // 3.5 rounds to 4
      expect(find.text('Would take again'), findsWidgets);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Strictness: Strict'), findsOneWidget);
      expect(find.text('Marks: 80-89'), findsOneWidget);
      expect(tester.takeException(), isNull); // no overflow error
    });

    testWidgets('no summary card before anyone answers', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RatingFactorsCard(
            kind: RatingKind.course,
            details: [RatingDetails()],
          ),
        ),
      );
      expect(find.text('What students say'), findsNothing);
    });
  });

  group('Reports and admin', () {
    ReportModel report(
      String reporter,
      String target,
      String reason,
      int minute, {
      String status = ReportStatus.open,
    }) => ReportModel(
      id: '${reporter}_$target',
      reporterId: reporter,
      type: 'post',
      targetId: target,
      postId: target,
      ownerId: 'u9',
      ownerAnonymousId: 'anonymous12345',
      content: 'A rude post about a teacher',
      reason: reason,
      status: status,
      createdAt: DateTime(2026, 12, 1, 10, minute),
    );

    test('reports about the same item are grouped, newest first', () {
      final groups = ReportGroup.build([
        report('a', 'p1', 'Spam', 1),
        report('b', 'p2', 'Other', 5, status: ReportStatus.dismissed),
        report('c', 'p1', 'Spam', 3),
        report('d', 'p1', 'Hate speech', 2),
      ]);
      expect(groups.map((g) => g.targetId), ['p2', 'p1']);
      final p1 = groups[1];
      expect(p1.reports.length, 3);
      expect(p1.reasonCounts, {'Spam': 2, 'Hate speech': 1});
      expect(p1.isOpen, isTrue);
      expect(groups[0].isOpen, isFalse);
      expect(ReportStatus.label(groups[0].status), 'Dismissed');
    });

    test('"admin" is accepted on the login form', () {
      expect(Validators.email('admin'), isNull);
      expect(Validators.email(' Admin '), isNull);
      expect(Validators.isAdminUsername('administrator'), isFalse);
      expect(Validators.email('notanemail'), isNotNull);
      expect(Validators.adminMessage('  '), isNotNull);
      expect(Validators.adminMessage('Please be respectful.'), isNull);
    });

    test('notice titles', () {
      expect(
        NoticeModel(id: 'n', userId: 'u', type: 'warning', message: '').title,
        'Warning from the admin',
      );
      expect(
        NoticeModel(
          id: 'n',
          userId: 'u',
          type: 'removed',
          message: '',
          contentType: 'review',
        ).title,
        'Your review was removed',
      );
    });

    testWidgets('Report is only offered on other people\'s posts', (
      tester,
    ) async {
      final post = PostModel(
        id: 'p1',
        userId: 'u2',
        anonymousId: 'anonymous22222',
        content: 'Hello everyone',
        createdAt: DateTime.now().toIso8601String(),
      );
      int reports = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PostCard(post: post, onReport: () => reports++),
                PostCard(post: post, isMine: true, onReport: () => reports++),
              ],
            ),
          ),
        ),
      );
      expect(find.byTooltip('More'), findsOneWidget); // not on my post
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(reports, 1);
    });

    testWidgets('report sheet needs a reason', (tester) async {
      String? reason;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                reason = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const ReportSheet(type: 'post'),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final send = find.widgetWithText(ElevatedButton, 'Send Report');
      expect(tester.widget<ElevatedButton>(send).onPressed, isNull);
      await tester.tap(find.text('Hate speech'));
      await tester.pump();
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(reason, 'Hate speech');
    });

    testWidgets('admin report card fits on 360px with big text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final group = ReportGroup.build([
        report('a', 'p1', 'Inappropriate or offensive', 1),
        report('b', 'p1', 'Harassment or bullying', 2),
      ]).single;
      String? tapped;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 900),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: AdminReportCard(
                  group: group,
                  isBusy: false,
                  onWarn: () => tapped = 'warn',
                  onRemove: () => tapped = 'remove',
                  onRemoveUser: () => tapped = 'user',
                  onDismiss: () => tapped = 'dismiss',
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Reported 2 times'), findsOneWidget);
      expect(find.text('By anonymous12345'), findsOneWidget);
      await tester.tap(find.text('Remove user'));
      expect(tapped, 'user');
      expect(tester.takeException(), isNull); // no overflow error
    });
  });
}
