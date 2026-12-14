#!/bin/sh
# listfirst.sh の合格条件。listfirst.sh と同じフォルダで実行する。
#   sh tests.sh          全場面
#   sh tests.sh 1 6 16   選んだ場面だけ
# 場面ごとに ./t/<実行ごとの名前>/<番号>/ を作って試す。消さないので、要らなくなった t/ は人が片付ける。

ROOT=$(pwd)
BASE="$ROOT/t/$(date +%Y%m%d%H%M%S)-$$"
TODAY=$(date +%Y-%m-%d)
PASS=0; FAIL=0

[ -f "$ROOT/listfirst.sh" ] || { echo "listfirst.sh がこのフォルダにありません"; exit 2; }

ok() { PASS=$((PASS + 1)); echo "OK $N"; }
ng() { FAIL=$((FAIL + 1)); echo "NG $N: $1"; echo "   出力: $(tail -n 3 "$D.out" 2>/dev/null | tr '\n' ' ')"; }
new() { D="$BASE/$N"; mkdir -p "$D"; : > "$D.out"; }
put() { mkdir -p "$D/$(dirname "$1")"; printf '%s\n' "$2" > "$D/$1"; }
lf() { sh "$ROOT/listfirst.sh" -C "$D" -w test "$@" > "$D.out" 2>&1; RC=$?; }
isdir() { [ -d "$D/$1" ]; }
isfile() { [ -f "$D/$1" ]; }
content() { cat "$D/$1" 2>/dev/null; }
logs() { [ -f "$D/log.md" ] && grep -c . "$D/log.md" || echo 0; }
# log.md を除いた、フォルダの中身の指紋
snap() { (cd "$D" && find . ! -name log.md | sort && find . -type f ! -name log.md -exec cksum {} + | sort); }

s1() { new; put next.md '- [A](./next/A/)'; lf sync
  if [ $RC = 0 ] && isdir next/A && [ "$(logs)" -ge 1 ]; then ok; else ng "next/A ができて、log.md に 1 行以上あるはず (rc=$RC)"; fi; }

s2() { new; put waiting.md '- [A](./next/A/)'; put next/A/x.txt x; lf sync
  if isdir waiting/A && ! isdir next/A && isfile waiting/A/x.txt && [ "$(content waiting.md)" = '- [A](./waiting/A/)' ]; then ok
  else ng "next/A → waiting/A、waiting.md が '- [A](./waiting/A/)' のはず。今: $(content waiting.md)"; fi; }

s3() { new; put next.md '- [B](./next/A/)'; put next/A/x.txt x; lf sync
  if isdir next/B && ! isdir next/A && [ "$(content next.md)" = '- [B](./next/B/)' ]; then ok
  else ng "next/A → next/B、next.md が '- [B](./next/B/)' のはず。今: $(content next.md)"; fi; }

s4() { new; put next.md '- [A](./archive/A/)'; put archive/A/x.txt x; lf sync
  if isdir next/A && ! isdir archive/A && [ "$(content next.md)" = '- [A](./next/A/)' ]; then ok
  else ng "archive/A → next/A、next.md が '- [A](./next/A/)' のはず。今: $(content next.md)"; fi; }

s5() { new; put next.md '- [A](./next/A/)'; put archive/A/x.txt x; b=$(snap); lf sync
  if [ $RC = 1 ] && [ "$(snap)" = "$b" ]; then ok; else ng "何も変えずに終了コード 1 のはず (rc=$RC)"; fi; }

s6() { new; put next/C/x.txt x; lf sync
  if isdir archive/C && ! isdir next/C; then ok; else ng "next/C → archive/C のはず"; fi; }

s7() { new; put next/C/x.txt x; put archive/C/y.txt y; lf sync
  if isdir "archive/C@$TODAY" && isdir archive/C && ! isdir next/C; then ok
  else ng "next/C → archive/C@$TODAY のはず。archive: $(ls "$D/archive" | tr '\n' ' ')"; fi; }

s8() { new; put next.md '- [A](./next/A/)'; put waiting.md '- [A](./waiting/A/)'; put next/A/x x; b=$(snap); lf sync
  if [ $RC = 1 ] && [ "$(snap)" = "$b" ]; then ok; else ng "A は二重なので何も変えずに終了コード 1 のはず (rc=$RC)"; fi; }

s9() { new; put next.md '- [電話](./projects/P/) 見積'; lf sync
  if [ "$(content next.md)" = '- [電話](./projects/P/) 見積' ] && ! isdir next && ! isdir projects; then ok
  else ng "参照の行なので何も変わらないはず"; fi; }

s10() { new; put next.md '- [電話](./projects/P/) 見積'; put projects.md '- [P](./projects/P/)'; put projects/P/x x; lf check
  if [ $RC = 0 ]; then ok; else ng "問題なしで終了コード 0 のはず (rc=$RC)"; fi; }

s11() { new; put projects.md '- [P](./projects/P/)'; put projects/P/x x; lf check
  if [ $RC = 1 ] && grep -q P "$D.out"; then ok; else ng "次の一手が無い P を出して終了コード 1 のはず (rc=$RC)"; fi; }

s12() { new; put next.md '- [電話](./projects/Q/)'; lf check
  if [ $RC = 1 ] && grep -q Q "$D.out"; then ok; else ng "参照切れの Q を出して終了コード 1 のはず (rc=$RC)"; fi; }

s13() { new; printf '%s\n' '# 今週' '' '- 田中さんに電話する' '' '- [ ] 未整理' > "$D/next.md"; b=$(cat "$D/next.md"); lf sync
  if [ "$(content next.md)" = "$b" ] && ! isdir next; then ok; else ng "素の行だけなので何も変わらないはず"; fi; }

s14() { n=請求書送付_12月; bad=""
  N=14a; new; put next.md "- [$n](./next/$n/)"; lf sync; isdir "next/$n" || bad="$bad 作る"
  N=14b; new; put waiting.md "- [$n](./next/$n/)"; put "next/$n/x" x; lf sync
  { isdir "waiting/$n" && [ "$(content waiting.md)" = "- [$n](./waiting/$n/)" ]; } || bad="$bad 移す"
  N=14c; new; put next.md "- [${n}2](./next/$n/)"; put "next/$n/x" x; lf sync; isdir "next/${n}2" || bad="$bad 改名"
  N=14d; new; put next.md "- [$n](./archive/$n/)"; put "archive/$n/x" x; lf sync; isdir "next/$n" || bad="$bad 戻す"
  N=14; if [ -z "$bad" ]; then ok; else D="$BASE/14d"; ng "日本語の名前で失敗:$bad"; fi; }

s15() { bad=""
  N=15a; new; put next.md '- [A](./next/A/)'; b=$(snap); lf sync --dry-run
  { [ "$(snap)" = "$b" ] && ! isfile log.md && [ -s "$D.out" ]; } || bad="$bad 作る"
  N=15b; new; put waiting.md '- [A](./next/A/)'; put next/A/x x; b=$(snap); lf sync --dry-run
  { [ "$(snap)" = "$b" ] && ! isfile log.md && [ -s "$D.out" ]; } || bad="$bad 移す"
  N=15c; new; put next/C/x x; b=$(snap); lf sync --dry-run
  { [ "$(snap)" = "$b" ] && ! isfile log.md && [ -s "$D.out" ]; } || bad="$bad アーカイブ"
  N=15; if [ -z "$bad" ]; then ok; else D="$BASE/15c"; ng "dry-run で何か変わった、または計画が出なかった:$bad"; fi; }

s16() { bad=""
  for c in a b c d; do N=16$c; new
    case $c in
      a) put next.md '- [A](./next/A/)';;
      b) put waiting.md '- [A](./next/A/)'; put next/A/x x;;
      c) put next.md '- [B](./next/A/)'; put next/A/x x;;
      d) put next/C/x x;;
    esac
    lf sync; b=$(snap); l=$(logs); lf sync
    { [ $RC = 0 ] && [ "$(snap)" = "$b" ] && [ "$(logs)" = "$l" ]; } || bad="$bad $c"
  done
  N=16; if [ -z "$bad" ]; then ok; else ng "2 回目の sync で何か変わった:$bad"; fi; }

s17() { new; put next.md '- [A](./next/A/)'; put next/A/memo.md m; put inbox/a.pdf pdf; lf file inbox/a.pdf A
  if isfile next/A/a.pdf && ! isfile inbox/a.pdf && [ "$(logs)" -ge 1 ]; then ok; else ng "inbox/a.pdf → next/A/a.pdf のはず (rc=$RC)"; fi; }

s18() { new; put next.md '- [A](./next/A/)'; put next/A/a.pdf old; put inbox/a.pdf new; lf file inbox/a.pdf A
  if [ $RC = 1 ] && [ "$(content next/A/a.pdf)" = old ] && [ "$(content inbox/a.pdf)" = new ]; then ok
  else ng "同じ名前があるので何もせず終了コード 1 のはず (rc=$RC)"; fi; }

s19() { new; lf add next X --own; lf sync
  if grep -qxF -- '- [X](./next/X/)' "$D/next.md" 2>/dev/null && isdir next/X; then ok
  else ng "next.md に '- [X](./next/X/)' が足され、sync で next/X ができるはず。今: $(content next.md)"; fi; }

s20() { D="$BASE/20"; mkdir -p "$BASE"; grep -nE '(^|[[:space:];&|(`])rm[[:space:]]|sed[[:space:]]+-i' "$ROOT/listfirst.sh" | grep -vE '^[0-9]+:[[:space:]]*#' > "$D.out"
  if [ -s "$D.out" ]; then ng "rm か sed -i を使っている"; else ok; fi; }

# ここから: 役割の対応表(index.md の「## 役割」)と、行のどこかにある [名前](パス)
roles() { printf '%s\n' '# タスク' '' '## 役割' '' "$@" > "$D/index.md"; }

s21() { new; roles '- next: todo.txt'; put todo.txt '2026-12-15 署名して返す @[署名して返す](next/署名して返す/index.md) @home'; lf sync
  if isdir next/署名して返す; then ok; else ng "todo.txt の行から next/署名して返す ができるはず"; fi; }

s22() { new; roles '- next: todo.txt' '- waiting: todo.txt @待ち'; put todo.txt '2026-12-15 A社から返事待ち @[A](next/A/index.md) @待ち'; put next/A/index.md m; lf sync
  if isdir waiting/A && ! isdir next/A && [ "$(content todo.txt)" = '2026-12-15 A社から返事待ち @[A](waiting/A/index.md) @待ち' ]; then ok
  else ng "@待ち の行は waiting。next/A → waiting/A、リンク先が waiting/A/index.md のはず。今: $(content todo.txt)"; fi; }

s23() { new; roles '- next: todo.txt'; printf '%s\n' 'x 2026-12-16 2026-12-15 署名 @[A](next/A/index.md)' '2026-12-15 電話 @[B](next/B/index.md)' > "$D/todo.txt"
  put next/A/index.md m; put next/B/index.md m; lf sync
  if isdir archive/A && ! isdir next/A && isdir next/B; then ok; else ng "x で始まる行は完了なので next/A → archive/A、まだの B は next/B のままのはず"; fi; }

s24() { new; roles '- projects: projects/index.md' '- archive: projects/archive/'; put projects/index.md '- [P](P/index.md)'
  put projects/P/index.md p; put projects/Q/x q; put projects/archive/old/x o; lf sync
  if isdir projects/P && isdir projects/archive/Q && ! isdir projects/Q && isdir projects/archive/old && [ "$(content projects/index.md)" = '- [P](P/index.md)' ]; then ok
  else ng "リストが projects/index.md、archive が projects/archive。Q だけが projects/archive/Q へ移り、archive 自身は動かないはず"; fi; }

s25() { new; roles '- projects: projects/index.md'; put projects/index.md '- [R](../next/R/)'; put next/R/x r; lf sync
  if isdir projects/R && ! isdir next/R && [ "$(content projects/index.md)" = '- [R](R/)' ]; then ok
  else ng "リンク先はリストのファイルから見た相対パス。next/R → projects/R、リンク先が R/ のはず。今: $(content projects/index.md)"; fi; }

s26() { new; put next.md '- [A](next/A.md)'; put next/A.md a; b=$(snap); lf sync
  if [ $RC = 1 ] && [ "$(snap)" = "$b" ]; then ok; else ng "役割のフォルダの直下の md は 1 項目 1 フォルダに反するので、何もせず終了コード 1 のはず (rc=$RC)"; fi; }

s27() { new; put waiting.md '- [A](next/A/メモ.md)'; put next/A/メモ.md m; lf sync
  if isfile waiting/A/メモ.md && [ "$(content waiting.md)" = '- [A](waiting/A/メモ.md)' ]; then ok
  else ng "md のファイル名は残して waiting/A/メモ.md になるはず。今: $(content waiting.md)"; fi; }

s28() { new; roles '- next: todo.txt'; put todo.txt '2026-12-15 見積を送る @[請求書送付](projects/請求書送付/index.md)'
  put projects.md '- [請求書送付](projects/請求書送付/index.md)'; put projects/請求書送付/index.md p; lf check
  if [ $RC = 0 ]; then ok; else ng "todo.txt の行が projects を参照しているので、次の一手ありで終了コード 0 のはず (rc=$RC)"; fi; }

mkdir -p "$BASE"
[ $# -gt 0 ] || set -- 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28
for N in "$@"; do "s$N"; done
echo "合格 $PASS / $((PASS + FAIL))   (試した場所: $BASE)"
[ $FAIL = 0 ]
