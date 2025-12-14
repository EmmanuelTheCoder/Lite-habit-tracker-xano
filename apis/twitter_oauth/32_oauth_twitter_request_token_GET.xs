query "oauth/twitter/request_token" verb=GET {
  api_group = "twitter-oauth"

  input {
    text redirect_uri? filters=trim
  }

  stack {
    var $oauth_callback {
      value = $input.redirect_uri
    }
  
    var $oauth_consumer_key {
      value = $env.twitter_consumer_key
    }
  
    var $oauth_consumer_secret {
      value = $env.twitter_consumer_secret
    }
  
    var $oauth_token_secret {
      value = ""
    }
  
    var $oauth_nonce {
      value = ""|uuid|md5:false
    }
  
    var $oauth_timestamp {
      value = now|format_timestamp:"U":"UTC"
    }
  
    var $params {
      value = {}
        |set:"oauth_consumer_key":$oauth_consumer_key
        |set:"oauth_nonce":$oauth_nonce
        |set:"oauth_signature_method":"HMAC-SHA1"
        |set:"oauth_timestamp":$oauth_timestamp
        |set:"oauth_version":"1.0"
        |set:"oauth_callback":$oauth_callback
    }
  
    var $url {
      value = "https://api.twitter.com/oauth/request_token"
    }
  
    var $method {
      value = "POST"
    }
  
    function.run twitter_get_parameter_string {
      input = {params: $params}
    } as $parameter_string
  
    function.run twitter_get_signature_base_string {
      input = {
        parameter_string: $parameter_string
        url             : $url
        method          : $method
      }
    } as $signature_base
  
    function.run twitter_calculate_signature {
      input = {
        consumer_secret   : $env.twitter_consumer_secret
        oauth_token_secret: ""
        signature_base    : $signature_base
      }
    } as $signature
  
    function.run twitter_get_authorization_header {
      input = {params: $params|set:"oauth_signature":$signature}
    } as $header
  
    api.request {
      url = $url
      method = "POST"
      headers = []
        |push:("Authorization: %s"|sprintf:$header)
    } as $api_1
  
    precondition ($api_1.response.status == 200) {
      error_type = "accessdenied"
      error = $api_1
        |get:"response.result.errors.0.message":null
    }
  
    var $parsed_result {
      value = $api_1.response.result|querystring_parse
    }
  
    var $redirect_uri {
      value = "https://api.twitter.com/oauth/authenticate"
        |url_addarg:"oauth_token":$parsed_result.oauth_token:false
    }
  
    db.add twitter_oauth_session {
      data = {
        created_at        : "now"
        oauth_token       : $parsed_result.oauth_token
        oauth_token_secret: $parsed_result.oauth_token_secret
      }
    } as $twitter_oauth_session_1
  }

  response = {authUrl: $redirect_uri}
}