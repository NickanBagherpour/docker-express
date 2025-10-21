const express = require('express');
const app = express();

app.get('/', (req, res) => {
  res.send('<h1>Welcome to this server!</h1>');
});

const PORT = 4000;
app.listen(PORT, () => {
  console.log(`Server listening on port ${PORT}`);
});