# Some build systems set this, but many tests rely on the current time
withr::local_envvar(
  SOURCE_DATE_EPOCH = NA,
  .local_envir = teardown_env()
)
