query "oauth/twitter/access_token" verb=GET {
  api_group = "twitter-oauth"

  input {
    text oauth_token? filters=trim
    text oauth_verifier? filters=trim
  }

  stack {
    db.get twitter_oauth_session {
      field_name = "oauth_token"
      field_value = $input.oauth_token
    } as $twitter_oauth_session
  
    precondition ($twitter_oauth_session != null) {
      error_type = "accessdenied"
      error = "Invalid Session"
    }
  
    db.del twitter_oauth_session {
      field_name = "id"
      field_value = $twitter_oauth_session.id
    }
  
    var $oauth_token_secret {
      value = $twitter_oauth_session.oauth_token_secret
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
        |set:"oauth_token":$input.oauth_token
    }
  
    var $url {
      value = "https://api.twitter.com/oauth/access_token"
    }
  
    var $method {
      value = "POST"
    }
  
    function.run twitter_get_parameter_string {
      input = {
        params: $params|set:"oauth_verifier":$input.oauth_verifier
      }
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
        oauth_token_secret: $oauth_token_secret
        signature_base    : $signature_base
      }
    } as $signature
  
    function.run twitter_get_authorization_header {
      input = {params: $params|set:"oauth_signature":$signature}
    } as $header
  
    api.request {
      url = $url
      method = "POST"
      params = {}
        |set:"oauth_verifier":$input.oauth_verifier
      headers = []
        |push:("Authorization: %s"|sprintf:$header)
        |push:"Content-Type: application/x-www-form-urlencoded"
    } as $api_1
  
    var $parsed_result {
      value = $api_1.response.result|querystring_parse
    }
  
    db.get "" {
      field_name = "twitter_oauth.user_id"
      field_value = $parsed_result.user_id
    } as $user
  
    conditional {
      if ($user != null) {
        db.edit "" {
          field_name = "id"
          field_value = $user.id
          data = {twitter_oauth: $parsed_result}
        } as $user
      }
    
      else {
        db.add "" {
          data = {
            created_at   : "now"
            name         : $parsed_result.screen_name
            twitter_oauth: $parsed_result
          }
        } as $user
      }
    }
  
    security.create_auth_token {
      table = ""
      extras = {}
      expiration = 86400
      id = $user.id
    } as $authToken
  }

  response = {authToken: $authToken}
}