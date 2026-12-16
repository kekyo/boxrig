#!/bin/bash
# Operate exclusively on the source repository's release. A retry can only add
# missing files to a draft or replace an empty upload left by a failed request.
set -euo pipefail
repo=kekyo/boxrig
tag=$GITHUB_REF_NAME
mode=$1
[[ $mode == draft || $mode == publish ]]
files=(verified/*)
[[ ${#files[@]} == 12 ]]
lookup() {
    gh api --paginate "repos/$repo/releases?per_page=100" |
        jq -sc --arg tag "$tag" '[.[][] | select(.tag_name == $tag)] |
            if length > 1 then error("ambiguous release") else .[0] end'
}
release=$(lookup)
if [[ $release == null && $mode == draft ]]; then
    gh release create "$tag" --verify-tag --draft --target main --repo "$repo"
    release=$(lookup)
fi
jq -e '.prerelease == false and (.draft | type == "boolean")' <<< "$release" >/dev/null
draft=$(jq -r .draft <<< "$release")
expected=$(sha256sum "${files[@]}" | jq -Rsc '
    split("\n") | map(select(length > 0) | split("  verified/") |
        {name:.[1], digest:("sha256:" + .[0]), state:"uploaded"}) | sort_by(.name)')
check_all() {
    jq -e --argjson expected "$expected" '
        (.assets | map({name, digest, state}) | sort_by(.name)) == $expected
    ' <<< "$release" >/dev/null || { echo "Unexpected attachments for $tag" >&2; exit 1; }
}
if [[ $mode == draft && $draft == true ]]; then
    # Reject conflicts before making any changes to this draft.
    jq -e --argjson expected "$expected" '
        (.assets | length == (unique_by(.name) | length)) and
        all(.assets[]; . as $asset | any($expected[];
            .name == $asset.name and
            (($asset.state == "uploaded" and $asset.digest == .digest) or
             ($asset.state == "starter" and $asset.size == 0))))' <<< "$release" >/dev/null ||
        { echo "Conflicting draft assets for $tag" >&2; exit 1; }
    for file in "${files[@]}"; do
        asset=$(jq -c --arg name "${file##*/}" '.assets[] | select(.name == $name)' <<< "$release")
        if [[ -n $asset ]]; then
            if [[ $(jq -r .state <<< "$asset") == uploaded ]]; then continue; fi
            id=$(jq -er '.id | numbers' <<< "$asset")
            gh api --method DELETE "repos/$repo/releases/assets/$id"
        fi
        gh release upload "$tag" "$file" --repo "$repo"
    done
    release=$(lookup)
fi
check_all
if [[ $mode == publish && $draft == true ]]; then
    # gh only evaluates --verify-tag when the --tag option is present.
    # https://github.com/cli/cli/blob/v2.103.3/pkg/cmd/release/edit/edit.go#L115-L124
    gh release edit "$tag" --tag "$tag" --draft=false --verify-tag --repo "$repo"
    release=$(lookup)
    jq -e '.draft == false and .prerelease == false' <<< "$release" >/dev/null
    check_all
fi
echo "draft=$(jq -r .draft <<< "$release")" >> "$GITHUB_OUTPUT"
