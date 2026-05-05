const axios = require('axios');
const KEY_ID = 'rzp_live_SRuwxqek1NJhN6';
const SECRET_KEY = process.argv[2]; // Pass it as argument

async function test() {
    try {
        const auth = Buffer.from(`${KEY_ID}:${SECRET_KEY}`).toString('base64');
        const response = await axios.get('https://api.razorpay.com/v1/offers', {
            headers: { Authorization: `Basic ${auth}` }
        });
        console.log('SUCCESS:', response.data);
    } catch (error) {
        console.log('ERROR:', error.response ? error.response.data : error.message);
    }
}
test();
