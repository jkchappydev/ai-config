#!/usr/bin/env bash
# 원격 Linux 서버에서 실행하는 읽기 전용 상태 점검 스크립트
# 사용: ssh <별칭> 'bash -s' < check.sh
# 변경 작업과 sudo 는 수행하지 않는다.

section() { echo; echo "== $1"; }

# 시스템 기본 정보
section "시스템"
if command -v hostnamectl >/dev/null 2>&1; then
  hostnamectl 2>/dev/null | grep -E "Static hostname|Operating System|Kernel|Hardware Model" | sed 's/^ *//'
else
  hostname; uname -srm
fi
echo "Uptime: $(uptime -p 2>/dev/null || uptime)"

# CPU 와 부하
section "CPU"
echo "Model: $(lscpu 2>/dev/null | awk -F: '/Model name/{gsub(/^ +/,"",$2); print $2; exit}')"
echo "Threads: $(nproc)"
echo "Loadavg: $(cut -d' ' -f1-3 /proc/loadavg)"

# 메모리
section "메모리"
free -h

# 디스크 (가상 파일시스템 제외)
section "디스크"
df -hT -x tmpfs -x devtmpfs -x squashfs -x overlay -x efivarfs 2>/dev/null

# 온도 (센서 오류값 제외)
section "온도"
found=0
for z in /sys/class/thermal/thermal_zone*/temp; do
  [ -r "$z" ] || continue
  t=$(( $(cat "$z") / 1000 ))
  [ "$t" -gt -50 ] || continue
  echo "$(cat "${z%/temp}/type") ${t}C"
  found=1
done
[ "$found" -eq 1 ] || echo "센서 없음"

# 실패한 systemd 서비스
section "실패한 서비스"
failed=$(systemctl --failed --no-legend --plain 2>/dev/null)
[ -n "$failed" ] && echo "$failed" || echo "없음"

# 외부 수신 포트
section "리스닝 포트"
ss -tlnH 2>/dev/null | awk '{print $4}' | sort -u

# Docker 엔진, 컨테이너, 디스크 사용량
section "Docker"
if ! command -v docker >/dev/null 2>&1; then
  echo "설치 안 됨"
elif ! docker info >/dev/null 2>&1; then
  echo "Service: $(systemctl is-active docker 2>/dev/null)"
  echo "접근 불가 (데몬 중지 또는 docker 그룹 권한 없음)"
else
  echo "Version: $(docker version -f '{{.Server.Version}}' 2>/dev/null)"
  echo "Service: $(systemctl is-active docker 2>/dev/null), enabled: $(systemctl is-enabled docker 2>/dev/null)"
  echo "Containers: $(docker ps -q | wc -l) running / $(docker ps -aq | wc -l) total"
  echo "Images: $(docker images -q | sort -u | wc -l)"

  # 컨테이너별 상태와 재시작 횟수
  echo "-- 컨테이너"
  ids=$(docker ps -aq)
  if [ -n "$ids" ]; then
    docker inspect -f '{{.Name}}	{{.State.Status}}	health={{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}	restarts={{.RestartCount}}' $ids | sed 's#^/##' | head -30
  else
    echo "없음"
  fi

  # 외부(모든 인터페이스)에 공개된 포트는 ufw 를 우회하므로 따로 표시
  echo "-- 외부 공개 포트"
  public=$(docker ps --format '{{.Names}}	{{.Ports}}' | grep -E '(0\.0\.0\.0|\[::\]):[0-9]+->' || true)
  [ -n "$public" ] && echo "$public" || echo "없음"

  # 디스크 사용량과 회수 가능 공간
  echo "-- 디스크 사용량"
  docker system df 2>/dev/null
fi

# 패키지 업데이트
section "업데이트"
if command -v apt >/dev/null 2>&1; then
  echo "Upgradable: $(apt list --upgradable 2>/dev/null | grep -c upgradable)"
fi
[ -f /var/run/reboot-required ] && echo "Reboot: 필요" || echo "Reboot: 불필요"

# SSH 와 보안 설정
section "보안"
grep -hE "^\s*(PasswordAuthentication|PermitRootLogin|Port)\b" \
  /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null
for svc in fail2ban ufw; do
  if systemctl list-unit-files "$svc.service" >/dev/null 2>&1 && systemctl list-unit-files "$svc.service" | grep -q "$svc"; then
    echo "$svc: $(systemctl is-active "$svc" 2>/dev/null)"
  else
    echo "$svc: 설치 안 됨"
  fi
done
sudo -n true 2>/dev/null && echo "sudo: 비밀번호 없이 가능" || echo "sudo: 비밀번호 필요"

# 최근 24시간 SSH 로그인 실패
section "SSH 로그인 실패(24h)"
journalctl -u ssh -u sshd --since "24 hours ago" --no-pager 2>/dev/null | grep -c "Failed password"
