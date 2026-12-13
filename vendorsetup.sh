#
# SPDX-License-Identifier: Apache-2.0
#

# Apply the source patches redwood needs on PixelOS. Fixes live in common/,
# features in features/<name>/ and are applied after the fixes, in name
# order. Patches that are already applied are skipped, so this is safe to
# run on every envsetup.
#
# The patches only fit PixelOS. On any other ROM nothing is applied and the
# tree builds as it is. Set REDWOOD_PIXELOS=1 or 0 to override the check.

redwood_apply_patches() {
    local top="${T:-$(gettop)}"
    local repo="$top/device/xiaomi/redwood-patches"
    local patches patch dir subject pixelos=0

    # envsetup.sh is sourced into the caller's shell, and build.sh runs with
    # set -eo pipefail. Under -e any failing check would end envsetup half
    # way; under pipefail a grep -q that stops reading early fails its pipe
    # with SIGPIPE. Keep both off in here; local - restores them on return.
    local -
    set +e +o pipefail

    case "$REDWOOD_PIXELOS" in
    1|0)
        pixelos="$REDWOOD_PIXELOS"
        ;;
    "")
        # PixelOS syncs from PixelOS-AOSP, ships its Updater as net.pixelos.ota
        # and sets net.pixelos.version in vendor/custom
        if grep -rqs "PixelOS-AOSP" "$top/.repo/manifests/" ||
                [ -d "$top/packages/apps/Updater/app/src/main/java/net/pixelos" ] ||
                grep -rqs "net.pixelos.version" "$top/vendor/custom/config/"; then
            pixelos=1
        fi
        ;;
    *)
        echo "redwood: unknown REDWOOD_PIXELOS '$REDWOOD_PIXELOS', use 1 or 0" >&2
        return 1
        ;;
    esac
    if [ "$pixelos" != 1 ]; then
        echo "redwood: not a PixelOS tree, skipping the PixelOS patches" >&2
        return 0
    fi

    echo "redwood: applying the PixelOS patches" >&2

    for patches in "$repo/common" "$repo"/features/*/; do
        patches="${patches%/}"
        [ -d "$patches" ] || continue

        for patch in $(cd "$patches" && find . -name "*.patch" | sort); do
            patch="${patch#./}"
            dir="$top/$(dirname "$patch")"
            [ -d "$dir" ] || continue

            # Already applied. A later patch can change the same lines, so
            # also look for the commit itself, not just for its changes.
            if git -C "$dir" apply --check --reverse "$patches/$patch" &>/dev/null; then
                continue
            fi
            subject="$(git mailinfo /dev/null /dev/null < "$patches/$patch" | sed -n "s/^Subject: //p")"
            if [ -n "$subject" ] &&
                    grep -Fxq -- "$subject" < <(git -C "$dir" log -n 500 --format=%s); then
                continue
            fi

            if git -C "$dir" -c user.name=suvojeet-sengupta -c user.email=suvojitsengupta21@gmail.com \
                    am -q --3way "$patches/$patch" &>/dev/null; then
                echo "redwood: applied ${patches#"$repo/"}/$patch" >&2
            else
                git -C "$dir" am --abort &>/dev/null
                echo "redwood: failed to apply ${patches#"$repo/"}/$patch" >&2
            fi
        done
    done
}

redwood_apply_patches || true
unset -f redwood_apply_patches
