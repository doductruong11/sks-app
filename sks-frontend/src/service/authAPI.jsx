import axios from "axios";

const postLogin = (email, password) => {
  return axios.post("http://localhost:3000/api/auth/login", {
    email,
    password,
  });
};

const postRegister = (data) => {
  return axios.post("http://localhost:3000/api/auth/register", data);
};


export { postLogin, postRegister };