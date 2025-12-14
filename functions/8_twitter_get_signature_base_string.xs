function twitter_get_signature_base_string {
  input {
    text parameter_string? filters=trim
    text url? filters=trim
    text method? filters=trim
  }

  stack {
    var $signature_base {
      value = "%s&%s&%s"
        |sprintf:($input.method|url_encode_rfc3986):($input.url|url_encode_rfc3986):($input.parameter_string|url_encode_rfc3986)
    }
  }

  response = $signature_base
}