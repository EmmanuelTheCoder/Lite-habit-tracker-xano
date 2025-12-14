query "oauth/auth0/continue" verb=GET {
  api_group = "auth0-oauth"

  input {
    text code? filters=trim
    text redirect_uri? filters=trim
  }

  stack {
    api.request {
      url = "https://%s/oauth/token"|sprintf:$env.auth0_domain
      method = "POST"
      params = {}
        |set:"grant_type":"authorization_code"
        |set:"client_id":$env.auth0_clientid
        |set:"client_secret":$env.auth0_clientsecret
        |set:"code":$input.code
        |set:"redirect_uri":$input.redirect_uri
      headers = []
        |push:"content-type: application/x-www-form-urlencoded"
    } as $api_1
  
    precondition ($api_1.response.status == 200) {
      error = "Access Denied"
    }
  
    api.request {
      url = "https://%s/.well-known/jwks.json"|sprintf:$env.auth0_domain
      method = "GET"
    } as $jwks
  
    var $jwt_key {
      value = $jwks.response.result.keys|first
    }
  
    security.jws_decode {
      token = $api_1.response.result.id_token
      key = $jwt_key
      check_claims = {}
      signature_algorithm = "RS256"
      timeDrift = 0
    } as $crypto_1
  
    db.get "" {
      field_name = "auth0_oauth.sub"
      field_value = $crypto_1.sub
    } as $user
  
    conditional {
      if ($user == null) {
        var $name {
          value = $crypto_1.name
            |set_conditional:"":$crypto_1.nickname:($crypto_1.name|equals:$crypto_1.email)
        }
      
        db.add "" {
          data = {
            created_at : "now"
            name       : $name
            email      : $crypto_1.email
            auth0_oauth: {
            sub  : $crypto_1.sub
            name : $name
            email: $crypto_1.email
          }
          }
        } as $user
      }
    }
  
    security.create_auth_token {
      table = ""
      extras = ""
      expiration = 86400
      id = $user.id
    } as $token
  }

  response = {name: $user.name, token: $token, email: $user.email}
}