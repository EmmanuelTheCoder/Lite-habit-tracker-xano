query "oauth/auth0/init" verb=GET {
  api_group = "auth0-oauth"

  input {
    text redirect_uri? filters=trim
  }

  stack {
    var $authorization_url {
      value = "https://%s/authorize"
        |sprintf:$env.auth0_domain
        |url_addarg:"response_type":"code":false
        |url_addarg:"client_id":$env.auth0_clientid:false
        |url_addarg:"redirect_uri":$input.redirect_uri:false
        |url_addarg:"scope":"openid profile email":false
    }
  }

  response = {authUrl: $authorization_url}
}