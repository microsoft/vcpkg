"""
vulkan-ports updater script.

Updates version and SHA512 hash for a list of Vulkan related ports based on the latest GitHub archive.
"""

import hashlib
import json
import re
import urllib.request
from pathlib import Path

# ============================================================
# CONFIGURATION - Set version, port list, and paths here
# ============================================================
NEW_VERSION = "1.4.370.0"  # <-- TARGET VERSION

PORT_LIST = [
    "lunarg-vulkantools",
    "spirv-cross",
    "spirv-headers",
    "spirv-reflect",
    "spirv-tools",
    "vk-bootstrap",
    "volk",
    "vulkan-extensionlayer",
    "vulkan-headers",
    "vulkan-loader",
    "vulkan-sdk-components",
    "vulkan-tools",
    "vulkan-utility-libraries",
    "vulkan-validationlayers"
]

# Ports in this list will skip SHA512 hash fetching/updating and only update vcpkg.json
SKIP_HASH_PORTS = [
    "vulkan-sdk-components",
]

# Default archive filename pattern for GitHub tag downloads
DEFAULT_ARCHIVE_TEMPLATE = "vulkan-sdk-{version}.tar.gz"

# Port-specific archive filename templates (supports custom prefixes, suffixes, and extensions)
ARCHIVE_TEMPLATES = {
    "vk-bootstrap": "v{version}.tar.gz",
}

# Port-specific version transformations (applied to both GitHub tag URLs and vcpkg.json)
VERSION_TRANSFORMS = {
    "vk-bootstrap": lambda v: v[:-2] if v.endswith(".0") else v,
}

# Automatically resolve the ports directory relative to this script's location
SCRIPT_DIR = Path(__file__).resolve().parent.parent
PORTS_ROOT = SCRIPT_DIR / "ports"

overall_status = "OK"


# ============================================================
# TERMINAL CONFIGURATION
# ============================================================
COLORS = {
    "GREEN": "\033[92m",
    "YELLOW": "\033[93m",
    "RED": "\033[91m",
    "RESET": "\033[0m",
}

STATUS_PRIORITY = {"OK": 0, "WARN": 1, "ERROR": 2}


def print_status(level: str, message: str) -> None:
    """Prints a status message with color-coded prefix (only prefix is colored)."""
    if level == "OK":
        prefix = f"{COLORS['GREEN']}[OK]{COLORS['RESET']}"
    elif level == "WARN":
        prefix = f"{COLORS['YELLOW']}[WARN]{COLORS['RESET']}"
    elif level == "ERROR":
        prefix = f"{COLORS['RED']}[ERROR]{COLORS['RESET']}"
    else:
        prefix = f"[{level}]"

    print(f"{prefix}: {message}")


def update_overall_status(new_level: str) -> None:
    """Updates the global worst status if the new level is worse than the current one."""
    global overall_status
    if STATUS_PRIORITY.get(new_level, 0) > STATUS_PRIORITY.get(overall_status, 0):
        overall_status = new_level


def get_port_version(port_name: str, base_version: str) -> str:
    """Returns the port-specific version string (e.g., stripping trailing '.0')."""
    transform = VERSION_TRANSFORMS.get(port_name)
    return transform(base_version) if transform else base_version


def extract_repo_from_cmake(cmake_content: str) -> str | None:
    """Extracts the full repo path (org/name) from the REPO definition."""
    match = re.search(
        r'\bREPO\s+["\']?([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)["\']?',
        cmake_content,
    )
    return match.group(1) if match else None


def fetch_sha512_from_github(
    repo_full_path: str, version: str, port_name: str | None = None
) -> str | None:
    """Downloads the archive and returns its SHA512 hash."""
    effective_port = port_name or repo_full_path.split("/")[-1]
    template = ARCHIVE_TEMPLATES.get(effective_port, DEFAULT_ARCHIVE_TEMPLATE)
    archive_name = template.format(version=version)

    url = f"https://github.com/{repo_full_path}/archive/refs/tags/{archive_name}"
    try:
        with urllib.request.urlopen(url, timeout=180) as response:
            data = response.read()
        return hashlib.sha512(data).hexdigest().lower()
    except Exception as e:
        print()  # Ensure newline after inline status message
        print_status("ERROR", f'Failed to fetch archive for "{repo_full_path}" ({url}): {e}')
        update_overall_status("ERROR")
        return None


def update_dependency_versions(dependencies: list, base_version: str) -> None:
    """Updates 'version>=' constraints in a vcpkg.json dependency list."""
    for dep in dependencies:
        if isinstance(dep, dict) and "version>=" in dep:
            dep_name = dep.get("name", "")
            if dep_name in PORT_LIST:
                dep["version>="] = get_port_version(dep_name, base_version)


def update_vcpkg_json(json_path: Path, port_version: str) -> None:
    """Updates version, removes port-version, and updates dependency constraints in vcpkg.json."""
    if not json_path.exists():
        print_status("WARN", f'No vcpkg.json found in "{json_path.parent}".')
        update_overall_status("WARN")
        return

    print(f'Updating "{json_path}"...', end="", flush=True)
    try:
        with open(json_path, "r", encoding="utf-8") as f:
            data = json.load(f)

        data["version"] = port_version
        data.pop("port-version", None)  # Remove safely if exists

        if "dependencies" in data and isinstance(data["dependencies"], list):
            update_dependency_versions(data["dependencies"], NEW_VERSION)

        if "features" in data and isinstance(data["features"], dict):
            for feature in data["features"].values():
                if isinstance(feature, dict) and "dependencies" in feature:
                    update_dependency_versions(feature["dependencies"], NEW_VERSION)

        serialized = json.dumps(data, indent=2) + "\n"
        with open(json_path, "wb") as f:
            f.write(serialized.encode("utf-8"))
        print(f"{COLORS['GREEN']} ok{COLORS['RESET']}")
    except Exception as e:
        print()
        print_status("ERROR", f'Failed to update JSON for "{json_path.parent}": {e}')
        update_overall_status("ERROR")


def update_port(port_dir: Path) -> None:
    """Updates portfile.cmake (unless skipped) and vcpkg.json for a single port."""
    cmake_path = port_dir / "portfile.cmake"
    json_path = port_dir / "vcpkg.json"
    port_name = port_dir.name
    port_version = get_port_version(port_name, NEW_VERSION)

    if port_name in SKIP_HASH_PORTS:
        print(f'Skipping hash update for "{port_name}" (listed in SKIP_HASH_PORTS).')
        update_vcpkg_json(json_path, port_version)
        return

    # --- 1. Extract REPO & Fetch New Hash ---
    if not cmake_path.exists():
        print_status("WARN", f'No portfile.cmake in "{cmake_path}". Skipping.')
        update_overall_status("WARN")
        return

    cmake_content = cmake_path.read_text(encoding="utf-8")
    repo_name = extract_repo_from_cmake(cmake_content)

    if not repo_name:
        print_status("WARN", f'Could not find REPO definition in "{port_dir}". Skipping.')
        update_overall_status("WARN")
        return

    # Fetch archive and show status on the same line
    print(f'Fetching archive for "{repo_name}" ({port_version})...', end="", flush=True)
    new_hash = fetch_sha512_from_github(repo_name, port_version, port_name=port_name)

    if not new_hash:
        return

    print(f"{COLORS['GREEN']} ok{COLORS['RESET']}")

    # --- 2. Update Hash in portfile.cmake ---
    pattern = r"SHA512\s+\S+"

    if not re.search(pattern, cmake_content):
        print_status("WARN", f'No valid SHA512 pattern found in "{port_dir}". Skipping CMake update.')
        update_overall_status("WARN")
        return

    print(f'Updating SHA512 in "{cmake_path}"...', end="", flush=True)

    try:
        updated_cmake = re.sub(
            pattern,
            f"SHA512 {new_hash}",
            cmake_content,
            count=1,  # Replace only the first occurrence of "SHA512" in the file
        )
        # Force Unix line endings (LF) and UTF-8 without BOM
        updated_cmake = updated_cmake.replace("\r\n", "\n")

        with open(cmake_path, "wb") as f:
            f.write(updated_cmake.encode("utf-8"))
        print(f"{COLORS['GREEN']} ok{COLORS['RESET']}")
    except Exception as e:
        print()
        print_status("ERROR", f"Failed to write cmake file: {e}")
        update_overall_status("ERROR")
        return

    # --- 3. Update vcpkg.json ---
    update_vcpkg_json(json_path, port_version)


# ============================================================
# MAIN EXECUTION
# ============================================================
if __name__ == "__main__":
    print(f"Starting vulkan-ports update to version {NEW_VERSION}")
    print(f'Using ports root: "{PORTS_ROOT}"')

    if not PORTS_ROOT.is_dir():
        print_status("ERROR", f'Ports directory "{PORTS_ROOT}" does not exist.')
        raise SystemExit(1)

    for port in PORT_LIST:
        full_port_path = PORTS_ROOT / port
        if not full_port_path.is_dir():
            print_status("WARN", f'Directory "{full_port_path}" does not exist. Skipping.')
            update_overall_status("WARN")
            continue

        update_port(full_port_path)

    # Determine final color based on worst status (entire text colored)
    if overall_status == "ERROR":
        final_color = COLORS["RED"]
    elif overall_status == "WARN":
        final_color = COLORS["YELLOW"]
    else:
        final_color = COLORS["GREEN"]

    print("\n=== PORTS UPDATE COMPLETE ===")
    print(f"Final Result: {final_color}{overall_status}{COLORS['RESET']}")
    raise SystemExit(1 if overall_status == "ERROR" else 0)
