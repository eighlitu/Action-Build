#!/usr/bin/env bash
# Sourced after defconfig_utils.sh. Unselected options keep the vendor defaults.
configure_docker() {
  local network=${1:-Default} pids=${2:-false} flag suffix=''
  local -a flags=()
  case "$network" in
    Default) ;;
    BRIDGE_NETFILTER|NF_TABLES|BRIDGE_NETFILTER+NF_TABLES)
      flags+=(NET INET NETFILTER NETFILTER_ADVANCED NF_CONNTRACK NF_NAT NETFILTER_XTABLES
              NETFILTER_XT_MARK NETFILTER_XT_MATCH_ADDRTYPE NETFILTER_XT_MATCH_CONNTRACK)
      ;;
    *) echo "::error::Unknown DOCKER_NETWORK option"; return 1 ;;
  esac
  if [[ $network == *BRIDGE_NETFILTER* ]]; then
    flags+=(NAMESPACES NET_NS NETDEVICES NET_CORE VETH BRIDGE BRIDGE_NETFILTER
            IP_NF_IPTABLES IP_NF_FILTER IP_NF_MANGLE IP_NF_RAW IP_NF_NAT
            IP_NF_TARGET_MASQUERADE)
    suffix+=_BRNF
  fi
  if [[ $network == *NF_TABLES* ]]; then
    # iptables-nft needs address families and expressions in addition to the core.
    flags+=(IPV6 NF_TABLES NF_TABLES_INET NF_TABLES_IPV4 NF_TABLES_IPV6
            NFT_COMPAT NFT_CT NFT_NAT NFT_MASQ NFT_REDIR NFT_REJECT
            NFT_FIB_IPV4 NFT_FIB_IPV6 NFT_FIB_INET)
    suffix+=_NFT
    echo '::warning::NF_TABLES may change the GKI network ABI. Check vendor module compatibility.'
  fi
  if [[ $pids == true ]]; then
    flags+=(CGROUPS CGROUP_PIDS)
    suffix+=_PIDS
    echo '::warning::CGROUP_PIDS can break the GKI ABI and prevent boot with stock vendor modules.'
  fi
  [[ ${#flags[@]} -gt 0 ]] || return 0
  flags+=(IKCONFIG)
  for flag in "${flags[@]}"; do
    kcfg_set "CONFIG_${flag}=y"
  done
  echo "docker_flags=${flags[*]}" >> "$GITHUB_OUTPUT"
  echo "docker_suffix=$suffix" >> "$GITHUB_OUTPUT"
}

verify_docker_config() {
  local config=$1 flag missing=0
  shift
  for flag in "$@"; do
    if ! grep -Fxq "CONFIG_${flag}=y" "$config"; then
      echo "::error::AnyKernel3/Image is missing CONFIG_${flag}=y"
      missing=1
    fi
  done
  [[ $missing == 0 ]] || return 1
  printf 'Verified built-in Docker options in AnyKernel3/Image\n\n' >> "$GITHUB_STEP_SUMMARY"
  printf -- '- `CONFIG_%s=y`\n' "$@" >> "$GITHUB_STEP_SUMMARY"
}
