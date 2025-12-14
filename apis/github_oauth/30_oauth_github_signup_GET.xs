// This endpoint handles signup only. If the user already has signed up through Github, then this endpoint will throw an error message.
query "oauth/github/signup" verb=GET {
  api_group = "github-oauth"

  input {
    text code? filters=trim
    text redirect_uri? filters=trim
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
    } as $existing_user
  
    precondition ($existing_user == null) {
      error_type = "accessdenied"
      error = "There is already an account with these credentials. Try logging in instead."
    }
  
    db.add "" {
      data = {
        created_at  : "now"
        name        : $github_user.name
        email       : $github_user.email
        password    : ""
        github_oauth: {
        id   : $github_user.id
        name : $github_user.name
        email: $github_user.email
      }
      }
    } as $new_user
  
    security.create_auth_token {
      table = ""
      extras = {}
      expiration = 86400
      id = $new_user.id
    } as $token
  }

  response = {
    token: $token
    name : $github_user.name
    email: $github_user.email
  }
}