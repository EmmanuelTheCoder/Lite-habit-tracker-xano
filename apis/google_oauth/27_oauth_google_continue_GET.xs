// This endpoint handles both login and signup depending on the state of the user account.
query "oauth/google/continue" verb=GET {
  api_group = "google-oauth"

  input {
    text code? filters=trim
    text redirect_uri? filters=trim
  }

  stack {
    function.run google_oauth_getaccesstoken {
      input = {code: $input.code, redirect_uri: $input.redirect_uri}
    } as $token
  
    function.run google_oauth_getuserinfo {
      input = {token: $token}
    } as $userinfo
  
    db.get "" {
      field_name = "google_oauth.id"
      field_value = $userinfo.id
    } as $user
  
    conditional {
      if ($user == null) {
        db.add "" {
          data = {
            created_at  : "now"
            name        : $userinfo.name
            email       : $userinfo.email
            google_oauth: {
            id   : $userinfo.id
            name : $userinfo.name
            email: $userinfo.email
          }
          }
        } as $user
      }
    }
  
    security.create_auth_token {
      table = ""
      extras = {}
      expiration = 86400
      id = $user.id
    } as $token
  }

  response = {
    token: $token
    name : $userinfo.name
    email: $userinfo.email
  }
}