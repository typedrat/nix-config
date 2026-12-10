set -euo pipefail

pkg_file="packages/krita-ai-diffusion/package.nix"
repo=Acly/krita-ai-diffusion

auth_args=()
if [[ -n ${GITHUB_TOKEN:-} ]]; then
  auth_args=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi

api() {
  curl -sf "${auth_args[@]}" "https://api.github.com/repos/$repo$1"
}

# Follow the newest published release, pre-releases included. The API lists
# releases newest first.
tag=$(api "/releases?per_page=20" | jq -r '[.[] | select(.draft | not)][0].tag_name')
if [[ -z $tag || $tag == null ]]; then
  echo "krita-ai-diffusion: could not determine the latest release" >&2
  exit 1
fi
version=${tag#v}

# Pre-release tags are moved to new commits under the same version, so the
# tag is resolved to a commit on every run. Annotated tags point at a tag
# object, which has to be dereferenced once more.
ref=$(api "/git/ref/tags/$tag")
sha=$(jq -r '.object.sha' <<< "$ref")
if [[ $(jq -r '.object.type' <<< "$ref") == tag ]]; then
  sha=$(api "/git/tags/$sha" | jq -r '.object.sha')
fi
if [[ ! $sha =~ ^[0-9a-f]{40}$ ]]; then
  echo "krita-ai-diffusion: could not resolve tag $tag to a commit" >&2
  exit 1
fi

current_version=$(sed -n 's/^  version = "\(.*\)";$/\1/p' "$pkg_file" | head -n1)
current_rev=$(sed -n 's/^    rev = "\([0-9a-f]\{40\}\)";$/\1/p' "$pkg_file" | head -n1)
if [[ -z $current_version || -z $current_rev ]]; then
  echo "krita-ai-diffusion: could not read the current version and rev from $pkg_file" >&2
  exit 1
fi

if [[ $version == "$current_version" && $sha == "$current_rev" ]]; then
  echo "krita-ai-diffusion is up to date at $version ($sha)" >&2
  exit 0
fi

hash=$(nix-prefetch-git --quiet --fetch-submodules --rev "$sha" "https://github.com/$repo.git" | jq -r '.hash')
if [[ -z $hash || $hash == null ]]; then
  echo "krita-ai-diffusion: could not prefetch $sha" >&2
  exit 1
fi

sed -i "s|^  version = \".*\";|  version = \"$version\";|" "$pkg_file"
sed -i "s|^    rev = \"[0-9a-f]*\";|    rev = \"$sha\";|" "$pkg_file"
sed -i "s|^    hash = \"sha256-[^\"]*\";|    hash = \"$hash\";|" "$pkg_file"

if [[ $version == "$current_version" ]]; then
  message="krita-ai-diffusion: $version, tag $tag moved ${current_rev:0:10} -> ${sha:0:10}"
else
  message="krita-ai-diffusion: $current_version -> $version"
fi
echo "$message" >&2

if [[ -n ${COMMIT_MESSAGE_FILE:-} ]]; then
  echo "$message" > "$COMMIT_MESSAGE_FILE"
fi
