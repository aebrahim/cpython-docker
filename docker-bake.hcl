# Build every supported CPython release for amd64 and arm64:
#
#   docker buildx bake                    # all versions, both platforms
#   docker buildx bake python-3_15        # one version
#   docker buildx bake test               # smoke tests, native platform
#
# C library versions are pinned in the Dockerfile and shared by every CPython
# version, so their stages are built once and reused across the matrix.

variable "IMAGE" {
  default = "python-from-source"
}

# One entry per supported minor version. Keep the 3.14 entry in sync with the
# PYTHON_VERSION / PYTHON_SHA256 defaults in the Dockerfile.
variable "PYTHON_RELEASES" {
  default = [
    { minor = "3.14", version = "3.14.11", sha256 = "700b6544c39dab58dcde2d9358e77a3408995aa1bf9fa6eb51105432fe4e6335" },
    { minor = "3.15", version = "3.15.3",  sha256 = "56662f9aa410e0477977b21dcda5f81884e5e0083c915e7259d2f4ccde4fb1a8" },
  ]
}

group "default" {
  targets = ["python"]
}

target "python" {
  name      = "python-${replace(py.minor, ".", "_")}"
  matrix    = { py = PYTHON_RELEASES }
  context   = "."
  target    = "runtime"
  platforms = ["linux/amd64", "linux/arm64"]
  args = {
    PYTHON_VERSION = py.version
    PYTHON_SHA256  = py.sha256
  }
  tags = ["${IMAGE}:${py.version}", "${IMAGE}:${py.minor}"]
  # Same layer compression as release.yml (applies with --push; --load
  # replaces the output).
  output = ["type=image,compression=zstd,compression-level=3,force-compression=true,oci-mediatypes=true"]
}

target "test" {
  name    = "test-${replace(py.minor, ".", "_")}"
  matrix  = { py = PYTHON_RELEASES }
  context = "."
  target  = "test"
  args = {
    PYTHON_VERSION = py.version
    PYTHON_SHA256  = py.sha256
  }
  output = ["type=cacheonly"]
}
