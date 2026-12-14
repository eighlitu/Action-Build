#!/usr/bin/env bash
# Sourced in kernel_workspace after repo init. The July manifest still tracks
# moving OnePlus branches. Pin the last published common tree as of July 23
# and the two PLK110_16.0.9.400(CN01) releases.
readonly OP15_COMMON=d9053b907db4bb5da938e9cf947d0ae32302ceaf
readonly OP15_SOC=fc30e54174d254ff7f33622a9278e4435f6718d2
readonly OP15_MODULES=5ab2a689ff87d7d28c511f1762cf41c1b90d965a

check_oneplus15_revision() {
  local actual
  actual=$(git -C "$1" rev-parse HEAD) || return 1
  if [[ "$actual" != "$2" ]]; then
    echo "::error::$1 expected $2, got $actual"
    return 1
  fi
  echo "$1 @ $actual"
}

pin_oneplus15_sources() {
  check_oneplus15_revision .repo/manifests "$MANIFEST_BRANCH" || return 1
  mkdir -p .repo/local_manifests
  cat > .repo/local_manifests/oneplus_15_6.12.23.xml <<EOF
<manifest>
  <extend-project name="android_kernel_common_oneplus_sm8850" revision="$OP15_COMMON"/>
  <extend-project name="android_kernel_oneplus_sm8850" revision="$OP15_SOC"/>
  <extend-project name="android_kernel_modules_and_devicetree_oneplus_sm8850" revision="$OP15_MODULES"/>
</manifest>
EOF
}

verify_oneplus15_sources() {
  local common=kernel_platform/common
  check_oneplus15_revision "$common" "$OP15_COMMON" || return 1
  check_oneplus15_revision kernel_platform/soc-repo "$OP15_SOC" || return 1
  check_oneplus15_revision . "$OP15_MODULES" || return 1
  if ! grep -Fxq 'BRANCH=android16-6.12' "$common/build.config.constants" ||
     ! grep -Fxq 'KMI_GENERATION=5' "$common/build.config.constants"; then
    echo '::error::Expected android16-6.12 with KMI generation 5'
    return 1
  fi
  echo 'Verified android16-6.12 KMI_GENERATION=5'
}

# Called from kernel_platform/common only for the pinned Android 16 KMI 5 tree.
apply_oneplus15_docker_patches() {
  local dir="$GITHUB_WORKSPACE/kernel_workspace/Action-Build/patches/oneplus15-6.12.23"
  local -a patches=()
  local patch
  check_oneplus15_revision . "$OP15_COMMON" || return 1
  if [[ $CGROUP_PIDS == true ]]; then
    patches+=(fix_cgroup_limits_kabi_6.12.23.patch)
  fi
  if [[ $DOCKER_NETWORK == *BRIDGE_NETFILTER* || $DOCKER_NETWORK == *NF_TABLES* ]]; then
    patches+=(netfilter-netns-kmi.patch)
  fi
  if [[ $DOCKER_NETWORK == *BRIDGE_NETFILTER* ]]; then
    patches+=(bridge-skb-kmi.patch)
  fi
  for patch in "${patches[@]}"; do
    echo "Checking $patch"
    git apply --check "$dir/$patch" || return 1
  done
  for patch in "${patches[@]}"; do
    git apply "$dir/$patch" || return 1
    echo "Applied $patch"
  done
  echo "OKI_PATCHES=${patches[*]}" >> "$GITHUB_ENV"
}
