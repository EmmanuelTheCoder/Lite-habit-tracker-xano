// This endpoint handles login only. If the user has not already signed up through Github, then this endpoint will throw an error message.
query "oauth/github/login" verb=GET {
  api_group = "github-oauth"

  input {
    text redirect_uri? filters=trim
    text code? filters=trim
  }

  stack {
    function.run github_oauth_get_accesstoken {
      input = {code: $input.code, redirect_uri: $input.redirect_uri}
    } as $access_token
  
    function.run github_oauth_getuserinfo {
      input = {access_token: $access_token}
    } as $github_user
  
    db.get "" {
      field_name = "github_oauth.id"
      field_value = $github_user.id
    } as $user
  
    precondition ($user != null) {
      error_type = "notfound"
      error = "No user exists with these credentials. Try signing up instead."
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
    name : $github_user.name
    email: $github_user.email
  }
}