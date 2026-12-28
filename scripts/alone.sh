# 스크린샷은 혼자 찍는다 — 다른 세션의 빌드 · 시험 · 시뮬레이터와 겹치지 않게 이 Mac 의 잠금을 잡고 다시 시작한다.
# 촬영 스크립트 맨 앞에서: source "${0:A:h}/alone.sh"   (이미 잠금을 쥔 채 불렸으면 그대로 지나간다)
SCRIPT=${ZSH_ARGZERO:A}; ARGV0=("$@")
() {
  local lock=$HOME/.claude/locks/heavy.sh pid=$$
  [[ -x $lock && -z ${HEAVY_HELD:-} ]] || return 0   # HEAVY_HELD=1: 부르는 쪽이 이미 차례를 쥐고 있다
  while (( pid > 1 )); do
    [[ $(ps -o comm= -p $pid) = *lockf ]] && return 0
    pid=$(( $(ps -o ppid= -p $pid) ))
  done
  echo "차례를 기다립니다 (스크린샷은 혼자 찍는다)"
  exec $lock /bin/zsh $SCRIPT "${ARGV0[@]}"
}
