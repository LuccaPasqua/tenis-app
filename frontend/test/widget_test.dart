import 'package:flutter_application_1/repositories/match_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('vitória em 2 sets', () {
    expect(MatchRepository.winnerOf([[6, 3], [7, 5]]), 0);
  });

  test('vitória em 3 sets', () {
    expect(MatchRepository.winnerOf([[6, 4], [3, 6], [6, 7]]), 1);
  });

  test('recusa placares inválidos', () {
    expect(() => MatchRepository.winnerOf([[6, 5], [6, 0]]), throwsException);
    expect(() => MatchRepository.winnerOf([[8, 6], [6, 0]]), throwsException);
  });

  test('recusa partida incompleta ou com set sobrando', () {
    expect(() => MatchRepository.winnerOf([[6, 4], [4, 6]]), throwsException);
    expect(() => MatchRepository.winnerOf([[6, 4], [6, 4], [6, 4]]), throwsException);
  });
}
