// After the user completes authentication, the user gets sent back to the "redirect_uri" along with the "code" parameter. That page is then responsible for exchanging the "code" parameter for an access token via this function.
function github_oauth_get_accesstoken {
  input {
    text code? filters=trim
    text redirect_uri? filters=trim
  }

  stack {
    api.request {
      url = "https://github.com/login/oauth/access_token"
      method = "POST"
      params = {}
        |set:"client_id":$env.github_oauth_client_id
        |set:"client_secret":$env.github_oauth_secret
        |set:"code":$input.code
        |set:"redirect_uri":$input.redirect_uri
      headers = ""
    } as $api_1
  
    precondition (($api_1.response.result|get:"error") == null) {
      error = $api_1.response.result.error_description
    }
  }

  response = $api_1.response.result.access_token
}