// This endpoint is responsible for sending the user off to a Github webpage to authenticate. Once complete, the user will be redirected to where this request was initiated and then depending on your requirements, the user will go down the login, signup, or continue path.
query "oauth/github/init" verb=GET {
  api_group = "github-oauth"

  input {
    text redirect_uri? filters=trim
  }

  stack {
    function.run github_oauth_getauthurl {
      input = {redirect_uri: $input.redirect_uri}
    } as $github_authurl
  }

  response = {github_authurl: $github_authurl}
}