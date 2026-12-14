import 'package:eldermin_parent_app/core/models/student.dart';
import 'package:eldermin_parent_app/core/utils/grade_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('withGradePrefix', () {
    test('adds "Grade " when the value does not have it', () {
      expect(withGradePrefix('5 - A'), 'Grade 5 - A');
      expect(withGradePrefix('5'), 'Grade 5');
    });
    test('does not double it', () {
      expect(withGradePrefix('Grade 5 - A'), 'Grade 5 - A');
      expect(withGradePrefix('grade 5'), 'grade 5');
      expect(withGradePrefix('GRADE 5'), 'GRADE 5');
    });
    test('trims first', () {
      expect(withGradePrefix('  Grade 5 - A  '), 'Grade 5 - A');
      expect(withGradePrefix('  5  '), 'Grade 5');
    });
    test('empty stays empty', () {
      expect(withGradePrefix(''), '');
      expect(withGradePrefix('   '), '');
      expect(withGradePrefix(null), '');
    });
    test('a word that merely starts with "grade" still gets the prefix', () {
      expect(withGradePrefix('Gradient 3'), 'Grade Gradient 3');
    });
  });

  group('Student.gradeLabel', () {
    Student s(String grade, [String? section]) =>
        Student(id: '1', firstName: 'A', lastName: 'B', currentGrade: grade, currentSection: section);
    test('both stored formats render the same', () {
      expect(s('5', 'A').gradeLabel, 'Grade 5 - A');
      expect(s('Grade 5', 'A').gradeLabel, 'Grade 5 - A');
    });
    test('no section, and no grade', () {
      expect(s('Grade 7').gradeLabel, 'Grade 7');
      expect(s('').gradeLabel, '');
    });
  });
}
