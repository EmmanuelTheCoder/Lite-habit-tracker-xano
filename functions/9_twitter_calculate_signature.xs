function twitter_calculate_signature {
  input {
    text consumer_secret? filters=trim
    text oauth_token_secret? filters=trim
    text signature_base? filters=trim
  }

  stack {
    var $key {
      value = "%s&%s"
        |sprintf:($input.consumer_secret|url_encode_rfc3986):($input.oauth_token_secret|url_encode_rfc3986)
    }
  
    var $signature {
      value = $input.signature_base
        |hmac_sha1:$key:true
        |base64_encode
    }
  }

  response = $signature
}