#!/usr/bin/env bash
# Finds, starts or creates an Android emulator (AVD) to run the app.
#
# Usage:
#   tool/emulator.sh                       interactive: start an AVD or create one
#   tool/emulator.sh --list                list AVDs, running emulators and images
#   tool/emulator.sh --start NAME          start AVD NAME and wait for boot
#   tool/emulator.sh --create NAME [--image PKG] [--device ID]
#                                          create an AVD (defaults below)
#   tool/emulator.sh --check               check SDK, tools and KVM only
#
# Then: cd apps/cruzatema && flutter run
set -euo pipefail

readonly DEFAULT_IMAGE="system-images;android-36;google_apis_playstore;x86_64"
readonly DEFAULT_DEVICE="pixel_7"
readonly DEVICE_PRESETS=(pixel_7 pixel_8 pixel_9_pro_xl small_phone medium_phone)
readonly BOOT_TIMEOUT=240

# --- output -----------------------------------------------------------------

if [[ -t 1 ]]; then
  bold=$'\e[1m' red=$'\e[31m' green=$'\e[32m' yellow=$'\e[33m' reset=$'\e[0m'
else
  bold='' red='' green='' yellow='' reset=''
fi
info() { printf '%s\n' "$*"; }
ok() { printf '%s✔%s %s\n' "$green" "$reset" "$*"; }
warn() { printf '%s!%s %s\n' "$yellow" "$reset" "$*" >&2; }
die() {
  printf '%s✘%s %s\n' "$red" "$reset" "$*" >&2
  exit 1
}

# --- SDK --------------------------------------------------------------------

find_sdk() {
  local candidate
  for candidate in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$HOME/Android/Sdk"; do
    if [[ -n "$candidate" && -d "$candidate" ]]; then
      SDK="$candidate"
      return
    fi
  done
  die "Android SDK não encontrado. Defina ANDROID_HOME (ex.: ~/Android/Sdk)."
}

find_tools() {
  EMULATOR="$SDK/emulator/emulator"
  ADB="$SDK/platform-tools/adb"
  AVDMANAGER="$SDK/cmdline-tools/latest/bin/avdmanager"
  SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
  local tool
  for tool in "$EMULATOR" "$ADB" "$AVDMANAGER" "$SDKMANAGER"; do
    [[ -x "$tool" ]] || die "Ferramenta ausente: $tool (instale pelo sdkmanager)."
  done
}

# Prints why hardware acceleration is unavailable, or nothing if it is.
kvm_problem() {
  [[ "$(uname -s)" == "Linux" ]] || return 0
  if [[ ! -e /dev/kvm ]]; then
    local vendor=intel
    grep -q -m1 svm /proc/cpuinfo && vendor=amd
    if ! grep -q -m1 -E 'vmx|svm' /proc/cpuinfo; then
      echo "a CPU não expõe virtualização (vmx/svm): ative-a na BIOS/UEFI."
    elif ! lsmod | grep -q "^kvm_$vendor"; then
      echo "o módulo kvm_$vendor não está carregado. Rode: sudo modprobe kvm_$vendor"
      echo "  Se falhar, veja 'sudo dmesg | grep -i kvm': 'disabled by bios' pede"
      echo "  ativar ${vendor^^}-V/SVM na BIOS/UEFI. VirtualBox aberto também pode impedir."
    else
      echo "/dev/kvm não existe embora kvm_$vendor esteja carregado."
    fi
  elif [[ ! -r /dev/kvm || ! -w /dev/kvm ]]; then
    echo "sem permissão em /dev/kvm. Rode: sudo usermod -aG kvm \"$USER\" e faça login de novo."
  fi
}

check_environment() {
  find_sdk
  find_tools
  ok "Android SDK em $SDK"
  local problem
  problem="$(kvm_problem)"
  if [[ -n "$problem" ]]; then
    warn "Sem aceleração KVM: $problem"
    return 1
  fi
  ok "Aceleração KVM disponível"
}

# --- queries ----------------------------------------------------------------

list_avds() { "$EMULATOR" -list-avds 2>/dev/null | grep -v '^INFO' || true; }

running_emulators() { "$ADB" devices 2>/dev/null | awk '/^emulator-[0-9]+\tdevice/ {print $1}'; }

# Installed phone images (x86_64, no TV/Wear/Automotive), as sdkmanager packages.
installed_images() {
  local dir rel
  [[ -d "$SDK/system-images" ]] || return 0
  while IFS= read -r dir; do
    rel="${dir#"$SDK"/system-images/}"
    case "$rel" in
      *automotive* | *android-tv* | *google-tv* | *android-wear*) continue ;;
    esac
    echo "system-images;${rel//\//;}"
  done < <(find "$SDK/system-images" -mindepth 3 -maxdepth 3 -type d -name x86_64 | sort -V)
}

avd_name_for() {
  local image="$1" device="$2" api
  api="$(cut -d';' -f2 <<<"$image")"
  echo "CruzaTema_${device}_${api/android-/API}"
}

# --- actions ----------------------------------------------------------------

print_list() {
  info "${bold}AVDs:${reset}"
  list_avds | sed 's/^/  /'
  info "${bold}Emuladores em execução:${reset}"
  running_emulators | sed 's/^/  /'
  info "${bold}Imagens de sistema instaladas:${reset}"
  installed_images | sed 's/^/  /'
}

create_avd() {
  local name="$1" image="$2" device="$3"
  if list_avds | grep -qx "$name"; then
    die "Já existe um AVD chamado $name."
  fi
  local path="$SDK/${image//;//}"
  if [[ ! -d "$path" ]]; then
    info "Baixando $image (pode demorar)..."
    yes | "$SDKMANAGER" --licenses >/dev/null 2>&1 || true
    "$SDKMANAGER" "$image" || die "Falha ao baixar $image."
  fi
  info "Criando $name ($device, $image)..."
  # "no" answers the custom hardware profile question.
  echo no | "$AVDMANAGER" --silent create avd --name "$name" --package "$image" --device "$device" \
    || die "avdmanager não conseguiu criar o AVD."
  # Lets the computer keyboard type into the emulator (the app reads it).
  local config="$HOME/.android/avd/$name.avd/config.ini"
  if [[ -f "$config" ]]; then
    sed -i 's/^hw.keyboard=no$/hw.keyboard=yes/' "$config"
  fi
  ok "AVD $name criado."
}

free_port() {
  local port used
  used="$(running_emulators | sed 's/emulator-//')"
  for port in $(seq 5554 2 5584); do
    grep -qx "$port" <<<"$used" || {
      echo "$port"
      return
    }
  done
  die "Nenhuma porta livre para o emulador (5554-5584)."
}

start_avd() {
  local name="$1"
  list_avds | grep -qx "$name" || die "AVD $name não existe. Veja: $0 --list"
  local problem
  problem="$(kvm_problem)"
  [[ -z "$problem" ]] || die "O emulador precisa de KVM: $problem"

  local port serial log
  port="$(free_port)"
  serial="emulator-$port"
  log="${TMPDIR:-/tmp}/emulator-$name.log"
  info "Iniciando $name em $serial (log: $log)..."
  nohup "$EMULATOR" -avd "$name" -port "$port" -netdelay none -netspeed full >"$log" 2>&1 &
  local pid=$!

  "$ADB" -s "$serial" wait-for-device &
  local waiter=$! elapsed=0
  until [[ "$("$ADB" -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]]; do
    kill -0 "$pid" 2>/dev/null || {
      kill "$waiter" 2>/dev/null || true
      die "O emulador encerrou. Últimas linhas do log:$(printf '\n')$(tail -n 15 "$log")"
    }
    if ((elapsed >= BOOT_TIMEOUT)); then
      die "O emulador não terminou de iniciar em ${BOOT_TIMEOUT}s (log: $log)."
    fi
    sleep 3
    elapsed=$((elapsed + 3))
  done
  kill "$waiter" 2>/dev/null || true
  ok "$name pronto em $serial."
  info "Para rodar o app: cd apps/cruzatema && flutter run -d $serial"
}

# --- interactive ------------------------------------------------------------

choose() {
  # choose PROMPT OPTION... -> echoes the chosen option.
  local prompt="$1"
  shift
  local options=("$@") i answer
  for i in "${!options[@]}"; do
    printf '  %d) %s\n' "$((i + 1))" "${options[$i]}" >&2
  done
  while true; do
    read -r -p "$prompt " answer
    if [[ "$answer" =~ ^[0-9]+$ ]] && ((answer >= 1 && answer <= ${#options[@]})); then
      echo "${options[$((answer - 1))]}"
      return
    fi
    warn "Escolha um número de 1 a ${#options[@]}."
  done
}

interactive_create() {
  info "${bold}Criar um AVD${reset}"
  local images=() image device name
  mapfile -t images < <(installed_images)
  if ! printf '%s\n' "${images[@]}" | grep -qx "$DEFAULT_IMAGE"; then
    images+=("$DEFAULT_IMAGE (baixar, recomendado)")
  fi
  info "Imagem de sistema:"
  image="$(choose "Imagem:" "${images[@]}")"
  image="${image%% *}"
  info "Aparelho:"
  device="$(choose "Aparelho:" "${DEVICE_PRESETS[@]}")"
  local suggested
  suggested="$(avd_name_for "$image" "$device")"
  read -r -p "Nome do AVD [$suggested]: " name
  name="${name:-$suggested}"
  create_avd "$name" "$image" "$device"
  CREATED="$name"
}

offer_start() {
  local answer
  read -r -p "Iniciar $1 agora? [S/n] " answer
  if [[ "${answer:-s}" =~ ^[sSyY]$ ]]; then
    start_avd "$1"
  fi
}

interactive() {
  check_environment || warn "Dá para criar AVDs, mas não para iniciá-los sem KVM."

  local running
  running="$(running_emulators)"
  if [[ -n "$running" ]]; then
    ok "Emulador já em execução: $(tr '\n' ' ' <<<"$running")"
    info "Para rodar o app: cd apps/cruzatema && flutter run"
    return
  fi

  local avds=()
  mapfile -t avds < <(list_avds)
  if ((${#avds[@]} == 0)); then
    warn "Nenhum AVD encontrado."
    local action
    action="$(choose "O que fazer?" "Criar um AVD" "Sair")"
    if [[ "$action" == "Sair" ]]; then
      return
    fi
    interactive_create
    offer_start "$CREATED"
    return
  fi

  info "${bold}AVDs disponíveis:${reset}"
  local choice
  choice="$(choose "Qual iniciar?" "${avds[@]}" "Criar um novo AVD" "Sair")"
  case "$choice" in
    "Sair") return ;;
    "Criar um novo AVD")
      interactive_create
      offer_start "$CREATED"
      ;;
    *) start_avd "$choice" ;;
  esac
}

usage() { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; }

main() {
  if (($# == 0)); then
    [[ -t 0 ]] || die "Modo interativo precisa de um terminal. Veja: $0 --help"
    interactive
    return
  fi
  local name='' image="$DEFAULT_IMAGE" device="$DEFAULT_DEVICE" action=''
  while (($#)); do
    case "$1" in
      --list | --check) action="${1#--}" ;;
      --start | --create)
        action="${1#--}"
        name="${2:?$1 precisa de um NOME}"
        shift
        ;;
      --image)
        image="${2:?--image precisa de um pacote}"
        shift
        ;;
      --device)
        device="${2:?--device precisa de um id}"
        shift
        ;;
      -h | --help)
        usage
        return
        ;;
      *) die "Opção desconhecida: $1 (veja --help)" ;;
    esac
    shift
  done
  find_sdk
  find_tools
  case "$action" in
    list) print_list ;;
    check) check_environment ;;
    create) create_avd "$name" "$image" "$device" ;;
    start) start_avd "$name" ;;
    *) die "Nada a fazer (veja --help)." ;;
  esac
}

main "$@"
