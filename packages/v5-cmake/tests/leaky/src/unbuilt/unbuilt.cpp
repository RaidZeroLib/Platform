#include "unbuilt/unbuilt.hpp"

// secret/ is in the project but doesn't ship, so this compiles here but not from the installed sources
#include "../../secret/secret.hpp"

int unbuilt() { return secret; }
