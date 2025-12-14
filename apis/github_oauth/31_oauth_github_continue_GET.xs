// This endpoint handles both Github login and signup depending on the state of the user account.
query "oauth/github/continue" verb=GET {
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
    } as $user
  
    conditional {
      if ($user == null) {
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
    name : $github_user.name
    token: $token
    email: $github_user.email
  }
}