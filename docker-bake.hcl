target "base" {
  secret = [
    "id=TYLER_ARTIFACTORY_USERNAME,env=TYLER_ARTIFACTORY_USERNAME",
    "id=TYLER_ARTIFACTORY_PASSWORD,env=TYLER_ARTIFACTORY_TOKEN"
  ]
}

target "test" {
  inherits = ["base"]
  target = "test"
  outputs = ["type=cacheonly"]
}

target "compile" {
  inherits   = ["base"]
  target = "compile"
  outputs    = ["type=cacheonly"]
}

target "publish" {
  inherits = ["base"]
  target = "publish"
  outputs = ["type=cacheonly"]
}
