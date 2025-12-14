// This endpoint handles login only. If the user has not already signed up through Google, then this endpoint will throw an error message.
query "oauth/google/login" verb=GET {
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
    } as $user_1
  
    precondition ($user_1 != null) {
      error_type = "notfound"
      error = "No user exists with these credentials. Try signing up instead."
    }
  
    security.create_auth_token {
      table = ""
      extras = {}
      expiration = 86400
      id = $user_1.id
    } as $token
  }

  response = {
    token: $token
    name : $userinfo.name
    email: $userinfo.email
  }
}