// This gets user information stored within Github which is retrieved via access token
function github_oauth_getuserinfo {
  input {
    text access_token? filters=trim
  }

  stack {
    api.request {
      url = "https://api.github.com/user"
      method = "GET"
      headers = []
        |push:("Authorization: token %s"|sprintf:$input.access_token)
        |push:("User-Agent: %s"|sprintf:$env.header_user_agent)
    } as $user
  }

  response = $user.response.result
}